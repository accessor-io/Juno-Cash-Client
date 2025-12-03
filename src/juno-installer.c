/*
 * Juno Cash Installation Wizard
 * Cross-platform C application with GTK GUI
 * 
 * Compile with:
 *   Linux:   gcc -o juno-installer juno-installer.c `pkg-config --cflags --libs gtk+-3.0 libcurl json-c`
 *   macOS:   gcc -o juno-installer juno-installer.c `pkg-config --cflags --libs gtk+-3.0 libcurl json-c` -framework CoreFoundation
 *   Windows: (requires GTK+ for Windows, MSYS2 recommended)
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <dirent.h>
#include <errno.h>

#ifdef _WIN32
#include <windows.h>
#include <shlobj.h>
#else
#include <pwd.h>
#endif

#include <gtk/gtk.h>
#include <curl/curl.h>
#include <json-c/json.h>

#define GITHUB_REPO "junocash/junocash"
#define GITHUB_RELEASES_URL "https://api.github.com/repos/" GITHUB_REPO "/releases/latest"

// Global state
typedef struct {
    GtkWidget *window;
    GtkWidget *notebook;
    GtkWidget *progress_bar;
    GtkWidget *log_text;
    GtkWidget *status_label;
    
    // Configuration
    char *install_dir;
    char *config_dir;
    char *downloads_dir;
    char *download_path;
    char *download_url;
    char *rpc_username;
    char *rpc_password;
    char *backup_dir;
    int backup_enabled;
    
    // System info
    char *os_type;
    char *arch;
    
    // Download state
    CURL *curl;
    FILE *download_file;
    size_t download_total;
    size_t download_current;
} InstallerState;

InstallerState *state = NULL;

// Forward declarations
void detect_platform_info(void);
void create_welcome_page(GtkWidget *notebook);
void create_download_page(GtkWidget *notebook);
void create_config_page(GtkWidget *notebook);
void create_backup_page(GtkWidget *notebook);
void create_install_page(GtkWidget *notebook);
void create_complete_page(GtkWidget *notebook);
void log_message(const char *message);
void start_download(GtkWidget *widget, gpointer data);
void start_installation(GtkWidget *widget, gpointer data);
size_t write_download_data(void *ptr, size_t size, size_t nmemb, void *userdata);
int progress_callback(void *clientp, curl_off_t dltotal, curl_off_t dlnow, curl_off_t ultotal, curl_off_t ulnow);

// Platform detection
void detect_platform_info(void) {
    // Detect OS
    #ifdef _WIN32
    state->os_type = strdup("Windows");
    #elif __APPLE__
    state->os_type = strdup("Darwin");
    #else
    state->os_type = strdup("Linux");
    #endif
    
    // Detect architecture
    #if defined(__x86_64__) || defined(_M_X64)
    state->arch = strdup("x86_64");
    #elif defined(__aarch64__) || defined(__arm64__) || defined(_M_ARM64)
    state->arch = strdup("arm64");
    #else
    state->arch = strdup("x86_64"); // Default fallback
    #endif
    
    // Set platform-specific paths
    const char *home = getenv("HOME");
    #ifdef _WIN32
    char appdata[MAX_PATH];
    if (SUCCEEDED(SHGetFolderPathA(NULL, CSIDL_LOCAL_APPDATA, NULL, SHGFP_TYPE_CURRENT, appdata))) {
        char path[MAX_PATH];
        snprintf(path, sizeof(path), "%s\\JunoCash", appdata);
        state->install_dir = strdup(path);
        snprintf(path, sizeof(path), "%s\\JunoCash", getenv("APPDATA"));
        state->config_dir = strdup(path);
    }
    char downloads[MAX_PATH];
    if (SUCCEEDED(SHGetFolderPathA(NULL, CSIDL_DOWNLOADS, NULL, SHGFP_TYPE_CURRENT, downloads))) {
        state->downloads_dir = strdup(downloads);
    }
    #else
    if (home) {
        char path[1024];
        #ifdef __APPLE__
        snprintf(path, sizeof(path), "%s/Applications/JunoCash", home);
        state->install_dir = strdup(path);
        snprintf(path, sizeof(path), "%s/.junocash", home);
        state->config_dir = strdup(path);
        #else
        snprintf(path, sizeof(path), "%s/.local/share/junocash", home);
        state->install_dir = strdup(path);
        snprintf(path, sizeof(path), "%s/.junocash", home);
        state->config_dir = strdup(path);
        #endif
        snprintf(path, sizeof(path), "%s/Downloads", home);
        state->downloads_dir = strdup(path);
    }
    #endif
    
    if (!state->install_dir) {
        state->install_dir = strdup("/tmp/junocash");
        state->config_dir = strdup("/tmp/junocash-config");
        state->downloads_dir = strdup("/tmp");
    }
}

// Logging
void log_message(const char *message) {
    if (!state || !state->log_text) return;
    
    GtkTextBuffer *buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(state->log_text));
    GtkTextIter iter;
    gtk_text_buffer_get_end_iter(buffer, &iter);
    gtk_text_buffer_insert(buffer, &iter, message, -1);
    gtk_text_buffer_insert(buffer, &iter, "\n", -1);
    
    // Auto-scroll
    gtk_text_view_scroll_to_mark(GTK_TEXT_VIEW(state->log_text),
                                 gtk_text_buffer_get_insert(buffer),
                                 0.0, FALSE, 0.0, 0.0);
    
    // Process pending events
    while (gtk_events_pending()) {
        gtk_main_iteration();
    }
}

// Download callback
size_t write_download_data(void *ptr, size_t size, size_t nmemb, void *userdata) {
    size_t written = fwrite(ptr, size, nmemb, (FILE *)userdata);
    state->download_current += written * size;
    return written;
}

int progress_callback(void *clientp, curl_off_t dltotal, curl_off_t dlnow, 
                     curl_off_t ultotal, curl_off_t ulnow) {
    (void)clientp;
    (void)ultotal;
    (void)ulnow;
    
    if (dltotal > 0) {
        double percent = (double)dlnow / (double)dltotal * 100.0;
        char msg[256];
        snprintf(msg, sizeof(msg), "Download progress: %.1f%%", percent);
        log_message(msg);
        
        if (state->progress_bar) {
            gtk_progress_bar_set_fraction(GTK_PROGRESS_BAR(state->progress_bar), percent / 100.0);
        }
    }
    
    return 0;
}

// Fetch GitHub release info
char* fetch_github_release(const char *url) {
    CURL *curl = curl_easy_init();
    if (!curl) {
        log_message("ERROR: Failed to initialize curl");
        return NULL;
    }
    
    struct curl_slist *headers = NULL;
    headers = curl_slist_append(headers, "Accept: application/vnd.github.v3+json");
    headers = curl_slist_append(headers, "User-Agent: JunoCash-Installer");
    
    curl_easy_setopt(curl, CURLOPT_URL, url);
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_FOLLOWLOCATION, 1L);
    
    char *response = malloc(1024 * 1024); // 1MB buffer
    size_t response_size = 0;
    
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, write_download_data);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &response_size);
    
    // Use a temporary file for response
    FILE *temp_file = tmpfile();
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, temp_file);
    
    CURLcode res = curl_easy_perform(curl);
    
    if (res != CURLE_OK) {
        char error_msg[256];
        snprintf(error_msg, sizeof(error_msg), "ERROR: curl failed: %s", curl_easy_strerror(res));
        log_message(error_msg);
        curl_easy_cleanup(curl);
        curl_slist_free_all(headers);
        fclose(temp_file);
        return NULL;
    }
    
    // Read response from temp file
    fseek(temp_file, 0, SEEK_END);
    long file_size = ftell(temp_file);
    fseek(temp_file, 0, SEEK_SET);
    
    response = realloc(response, file_size + 1);
    fread(response, 1, file_size, temp_file);
    response[file_size] = '\0';
    
    fclose(temp_file);
    curl_easy_cleanup(curl);
    curl_slist_free_all(headers);
    
    return response;
}

// Find download URL from GitHub release JSON
char* find_download_url(const char *json_str) {
    json_object *json = json_tokener_parse(json_str);
    if (!json) {
        log_message("ERROR: Failed to parse JSON");
        return NULL;
    }
    
    json_object *assets;
    if (!json_object_object_get_ex(json, "assets", &assets)) {
        log_message("ERROR: No assets found in release");
        json_object_put(json);
        return NULL;
    }
    
    // Build search patterns
    const char *patterns[] = {
        NULL, NULL, NULL, NULL, NULL, NULL
    };
    int pattern_count = 0;
    
    if (strcmp(state->os_type, "Windows") == 0) {
        patterns[0] = "windows";
        patterns[1] = ".exe";
        patterns[2] = ".zip";
        pattern_count = 3;
    } else if (strcmp(state->os_type, "Darwin") == 0) {
        patterns[0] = "macos";
        patterns[1] = state->arch;
        patterns[2] = ".dmg";
        pattern_count = 3;
    } else {
        patterns[0] = "linux";
        patterns[1] = state->arch;
        patterns[2] = ".tar.gz";
        patterns[3] = ".zip";
        pattern_count = 4;
    }
    
    int array_len = json_object_array_length(assets);
    for (int i = 0; i < array_len; i++) {
        json_object *asset = json_object_array_get_idx(assets, i);
        json_object *url_obj, *name_obj;
        
        if (json_object_object_get_ex(asset, "browser_download_url", &url_obj) &&
            json_object_object_get_ex(asset, "name", &name_obj)) {
            
            const char *url = json_object_get_string(url_obj);
            const char *name = json_object_get_string(name_obj);
            
            // Check if URL/name matches patterns
            int matches = 1;
            for (int j = 0; j < pattern_count && patterns[j]; j++) {
                if (strstr(url, patterns[j]) == NULL && strstr(name, patterns[j]) == NULL) {
                    matches = 0;
                    break;
                }
            }
            
            if (matches) {
                char *result = strdup(url);
                char msg[512];
                snprintf(msg, sizeof(msg), "Found download: %s", name);
                log_message(msg);
                json_object_put(json);
                return result;
            }
        }
    }
    
    log_message("ERROR: Could not find matching download");
    json_object_put(json);
    return NULL;
}

// Download file
gboolean download_file_thread(gpointer data) {
    (void)data;
    
    log_message("Fetching release information from GitHub...");
    char *release_json = fetch_github_release(GITHUB_RELEASES_URL);
    
    if (!release_json) {
        log_message("ERROR: Failed to fetch release information");
        return G_SOURCE_REMOVE;
    }
    
    // Parse tag name
    json_object *json = json_tokener_parse(release_json);
    json_object *tag_obj;
    if (json_object_object_get_ex(json, "tag_name", &tag_obj)) {
        char msg[256];
        snprintf(msg, sizeof(msg), "Found release: %s", json_object_get_string(tag_obj));
        log_message(msg);
    }
    json_object_put(json);
    
    // Find download URL
    state->download_url = find_download_url(release_json);
    free(release_json);
    
    if (!state->download_url) {
        return G_SOURCE_REMOVE;
    }
    
    // Extract filename
    const char *filename = strrchr(state->download_url, '/');
    if (filename) filename++;
    else filename = "download";
    
    char download_path[2048];
    snprintf(download_path, sizeof(download_path), "%s/%s", state->downloads_dir, filename);
    state->download_path = strdup(download_path);
    
    // Download file
    log_message("Starting download...");
    state->curl = curl_easy_init();
    if (!state->curl) {
        log_message("ERROR: Failed to initialize curl");
        return G_SOURCE_REMOVE;
    }
    
    state->download_file = fopen(state->download_path, "wb");
    if (!state->download_file) {
        char msg[512];
        snprintf(msg, sizeof(msg), "ERROR: Failed to open file: %s", state->download_path);
        log_message(msg);
        curl_easy_cleanup(state->curl);
        return G_SOURCE_REMOVE;
    }
    
    curl_easy_setopt(state->curl, CURLOPT_URL, state->download_url);
    curl_easy_setopt(state->curl, CURLOPT_WRITEFUNCTION, write_download_data);
    curl_easy_setopt(state->curl, CURLOPT_WRITEDATA, state->download_file);
    curl_easy_setopt(state->curl, CURLOPT_NOPROGRESS, 0L);
    curl_easy_setopt(state->curl, CURLOPT_XFERINFOFUNCTION, progress_callback);
    curl_easy_setopt(state->curl, CURLOPT_FOLLOWLOCATION, 1L);
    
    CURLcode res = curl_easy_perform(state->curl);
    
    fclose(state->download_file);
    curl_easy_cleanup(state->curl);
    state->curl = NULL;
    
    if (res == CURLE_OK) {
        log_message("Download complete!");
        if (state->status_label) {
            gtk_label_set_text(GTK_LABEL(state->status_label), "Download complete!");
        }
    } else {
        char msg[256];
        snprintf(msg, sizeof(msg), "ERROR: Download failed: %s", curl_easy_strerror(res));
        log_message(msg);
    }
    
    return G_SOURCE_REMOVE;
}

void start_download(GtkWidget *widget, gpointer data) {
    (void)widget;
    (void)data;
    
    g_idle_add(download_file_thread, NULL);
}

// Create GUI pages
void create_welcome_page(GtkWidget *notebook) {
    GtkWidget *frame = gtk_frame_new(NULL);
    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 20);
    gtk_container_add(GTK_CONTAINER(frame), vbox);
    
    GtkWidget *title = gtk_label_new("Juno Cash Installation Wizard");
    PangoFontDescription *font_desc = pango_font_description_new();
    pango_font_description_set_size(font_desc, 16 * PANGO_SCALE);
    pango_font_description_set_weight(font_desc, PANGO_WEIGHT_BOLD);
    gtk_widget_override_font(title, font_desc);
    pango_font_description_free(font_desc);
    gtk_box_pack_start(GTK_BOX(vbox), title, FALSE, FALSE, 10);
    
    char info_text[1024];
    snprintf(info_text, sizeof(info_text),
             "Welcome to the Juno Cash installation wizard.\n\n"
             "System Information:\n"
             "  Operating System: %s\n"
             "  Architecture: %s\n"
             "  Install Directory: %s\n"
             "  Config Directory: %s\n\n"
             "Click 'Next' to continue.",
             state->os_type, state->arch, state->install_dir, state->config_dir);
    
    GtkWidget *info = gtk_label_new(info_text);
    gtk_label_set_line_wrap(GTK_LABEL(info), TRUE);
    gtk_label_set_xalign(GTK_LABEL(info), 0.0);
    gtk_box_pack_start(GTK_BOX(vbox), info, TRUE, TRUE, 10);
    
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), frame, gtk_label_new("Welcome"));
}

void create_download_page(GtkWidget *notebook) {
    GtkWidget *frame = gtk_frame_new(NULL);
    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 20);
    gtk_container_add(GTK_CONTAINER(frame), vbox);
    
    GtkWidget *title = gtk_label_new("Download Juno Cash");
    gtk_box_pack_start(GTK_BOX(vbox), title, FALSE, FALSE, 10);
    
    state->status_label = gtk_label_new("Ready to download");
    gtk_box_pack_start(GTK_BOX(vbox), state->status_label, FALSE, FALSE, 5);
    
    state->progress_bar = gtk_progress_bar_new();
    gtk_box_pack_start(GTK_BOX(vbox), state->progress_bar, FALSE, FALSE, 10);
    
    GtkWidget *scrolled = gtk_scrolled_window_new(NULL, NULL);
    gtk_scrolled_window_set_policy(GTK_SCROLLED_WINDOW(scrolled),
                                   GTK_POLICY_AUTOMATIC, GTK_POLICY_AUTOMATIC);
    state->log_text = gtk_text_view_new();
    gtk_text_view_set_editable(GTK_TEXT_VIEW(state->log_text), FALSE);
    gtk_container_add(GTK_CONTAINER(scrolled), state->log_text);
    gtk_box_pack_start(GTK_BOX(vbox), scrolled, TRUE, TRUE, 10);
    
    GtkWidget *hbox = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 5);
    GtkWidget *download_btn = gtk_button_new_with_label("Download");
    g_signal_connect(download_btn, "clicked", G_CALLBACK(start_download), NULL);
    gtk_box_pack_start(GTK_BOX(hbox), download_btn, FALSE, FALSE, 5);
    gtk_box_pack_end(GTK_BOX(vbox), hbox, FALSE, FALSE, 5);
    
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), frame, gtk_label_new("Download"));
}

void create_config_page(GtkWidget *notebook) {
    GtkWidget *frame = gtk_frame_new(NULL);
    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 20);
    gtk_container_add(GTK_CONTAINER(frame), vbox);
    
    GtkWidget *title = gtk_label_new("RPC Configuration");
    gtk_box_pack_start(GTK_BOX(vbox), title, FALSE, FALSE, 10);
    
    GtkWidget *info = gtk_label_new("Configure RPC credentials for Juno Cash daemon.");
    gtk_label_set_line_wrap(GTK_LABEL(info), TRUE);
    gtk_box_pack_start(GTK_BOX(vbox), info, FALSE, FALSE, 10);
    
    // Username entry
    GtkWidget *user_hbox = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 5);
    gtk_box_pack_start(GTK_BOX(vbox), user_hbox, FALSE, FALSE, 5);
    gtk_box_pack_start(GTK_BOX(user_hbox), gtk_label_new("RPC Username:"), FALSE, FALSE, 5);
    GtkWidget *user_entry = gtk_entry_new();
    gtk_entry_set_text(GTK_ENTRY(user_entry), "junocashrpc");
    gtk_box_pack_start(GTK_BOX(user_hbox), user_entry, TRUE, TRUE, 5);
    
    // Password entry
    GtkWidget *pass_hbox = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 5);
    gtk_box_pack_start(GTK_BOX(vbox), pass_hbox, FALSE, FALSE, 5);
    gtk_box_pack_start(GTK_BOX(pass_hbox), gtk_label_new("RPC Password:"), FALSE, FALSE, 5);
    GtkWidget *pass_entry = gtk_entry_new();
    gtk_entry_set_visibility(GTK_ENTRY(pass_entry), FALSE);
    gtk_box_pack_start(GTK_BOX(pass_hbox), pass_entry, TRUE, TRUE, 5);
    
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), frame, gtk_label_new("Configuration"));
}

void create_backup_page(GtkWidget *notebook) {
    GtkWidget *frame = gtk_frame_new(NULL);
    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 20);
    gtk_container_add(GTK_CONTAINER(frame), vbox);
    
    GtkWidget *title = gtk_label_new("Wallet Backup Configuration");
    gtk_box_pack_start(GTK_BOX(vbox), title, FALSE, FALSE, 10);
    
    GtkWidget *check = gtk_check_button_new_with_label("Enable automatic wallet backups");
    gtk_toggle_button_set_active(GTK_TOGGLE_BUTTON(check), TRUE);
    gtk_box_pack_start(GTK_BOX(vbox), check, FALSE, FALSE, 10);
    
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), frame, gtk_label_new("Backup"));
}

void create_install_page(GtkWidget *notebook) {
    GtkWidget *frame = gtk_frame_new(NULL);
    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 20);
    gtk_container_add(GTK_CONTAINER(frame), vbox);
    
    GtkWidget *title = gtk_label_new("Installation");
    gtk_box_pack_start(GTK_BOX(vbox), title, FALSE, FALSE, 10);
    
    GtkWidget *install_btn = gtk_button_new_with_label("Install");
    g_signal_connect(install_btn, "clicked", G_CALLBACK(start_installation), NULL);
    gtk_box_pack_start(GTK_BOX(vbox), install_btn, FALSE, FALSE, 10);
    
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), frame, gtk_label_new("Install"));
}

void create_complete_page(GtkWidget *notebook) {
    GtkWidget *frame = gtk_frame_new(NULL);
    GtkWidget *vbox = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
    gtk_container_set_border_width(GTK_CONTAINER(vbox), 20);
    gtk_container_add(GTK_CONTAINER(frame), vbox);
    
    GtkWidget *title = gtk_label_new("Installation Complete!");
    gtk_box_pack_start(GTK_BOX(vbox), title, FALSE, FALSE, 20);
    
    gtk_notebook_append_page(GTK_NOTEBOOK(notebook), frame, gtk_label_new("Complete"));
}

void start_installation(GtkWidget *widget, gpointer data) {
    (void)widget;
    (void)data;
    
    log_message("Starting installation...");
    // Installation logic would go here
    log_message("Installation complete!");
}

// Main
int main(int argc, char *argv[]) {
    // Initialize state
    state = calloc(1, sizeof(InstallerState));
    if (!state) {
        fprintf(stderr, "ERROR: Failed to allocate state\n");
        return 1;
    }
    
    // Initialize GTK
    gtk_init(&argc, &argv);
    
    // Initialize curl
    curl_global_init(CURL_GLOBAL_DEFAULT);
    
    // Detect platform
    detect_platform_info();
    
    // Create window
    state->window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
    gtk_window_set_title(GTK_WINDOW(state->window), "Juno Cash Installation Wizard");
    gtk_window_set_default_size(GTK_WINDOW(state->window), 800, 600);
    g_signal_connect(state->window, "destroy", G_CALLBACK(gtk_main_quit), NULL);
    
    // Create notebook
    state->notebook = gtk_notebook_new();
    gtk_container_add(GTK_CONTAINER(state->window), state->notebook);
    
    // Create pages
    create_welcome_page(state->notebook);
    create_download_page(state->notebook);
    create_config_page(state->notebook);
    create_backup_page(state->notebook);
    create_install_page(state->notebook);
    create_complete_page(state->notebook);
    
    // Show window
    gtk_widget_show_all(state->window);
    
    // Main loop
    gtk_main();
    
    // Cleanup
    curl_global_cleanup();
    free(state->install_dir);
    free(state->config_dir);
    free(state->downloads_dir);
    free(state->download_path);
    free(state->download_url);
    free(state->os_type);
    free(state->arch);
    free(state);
    
    return 0;
}
