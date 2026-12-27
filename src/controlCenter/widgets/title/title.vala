namespace SwayNotificationCenter.Widgets {
    public class Title : BaseWidget {
        public override string widget_name {
            get {
                return "title";
            }
        }

        Gtk.Label title_widget;
        Gtk.Button clear_all_button;
        Gtk.ToggleButton dnd_button;

        // Default config values
        string title = "Notifications";
        bool has_clear_all_button = true;
        string button_text = "Clear All";
        bool has_dnd_button = false;
        string dnd_button_text = "Do Not Disturb";

        public Title (string suffix) {
            base (suffix);

            Json.Object ?config = get_config (this);
            if (config != null) {
                // Get title
                string ?title = get_prop<string> (config, "text");
                if (title != null) {
                    this.title = title;
                }
                // Get has clear-all-button
                bool found_clear_all;
                bool ?has_clear_all_button = get_prop<bool> (
                    config, "clear-all-button", out found_clear_all);
                if (found_clear_all) {
                    this.has_clear_all_button = has_clear_all_button;
                }
                // Get button text
                string ?button_text = get_prop<string> (config, "button-text");
                if (button_text != null) {
                    this.button_text = button_text;
                }
                // Get has dnd-button
                bool found_dnd;
                bool ?has_dnd_button = get_prop<bool> (config, "dnd-button", out found_dnd);
                if (found_dnd) {
                    this.has_dnd_button = has_dnd_button;
                }
                // Get dnd button text
                string ?dnd_button_text = get_prop<string> (config, "dnd-button-text");
                if (dnd_button_text != null) {
                    this.dnd_button_text = dnd_button_text;
                }
            }

            title_widget = new Gtk.Label (title);
            title_widget.set_hexpand (true);
            title_widget.set_halign (Gtk.Align.START);
            append (title_widget);

            if (has_dnd_button) {
                dnd_button = new Gtk.ToggleButton.with_label (dnd_button_text);
                noti_daemon.bind_property ("dnd", dnd_button, "active",
                                           BindingFlags.SYNC_CREATE | BindingFlags.BIDIRECTIONAL,
                                           null, null);
                dnd_button.set_can_focus (false);
                dnd_button.valign = Gtk.Align.CENTER;
                dnd_button.add_css_class ("control-center-dnd-button");
                append (dnd_button);
            }

            if (has_clear_all_button) {
                clear_all_button = new Gtk.Button.with_label (button_text);
                clear_all_button.clicked.connect (() => {
                    noti_daemon.request_dismiss_all_notifications (ClosedReasons.DISMISSED);
                });
                clear_all_button.set_sensitive (!notifications_widget.is_empty ());

                swaync_daemon.subscribe_v2.connect ((count) => {
                    clear_all_button.set_sensitive (count > 0);
                });
                clear_all_button.set_can_focus (false);
                clear_all_button.valign = Gtk.Align.CENTER;
                // Backwards compatible towards older CSS stylesheets
                clear_all_button.add_css_class ("control-center-clear-all");
                append (clear_all_button);
            }
        }
    }
}
