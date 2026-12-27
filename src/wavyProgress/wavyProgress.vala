namespace SwayNotificationCenter {
    /**
     * The wavy progress indicator of Material 3. Its colors are those of
     * "wavyprogress" and of the ".track" in it. The lengths are Material's, but
     * for a thicker line, which would be 4.
     */
    public class WavyProgress : Gtk.Widget {
        private const float THICKNESS = 6;
        /** The dot at the end, which has the track around it */
        private const float STOP = 3.5f;
        private const float AMPLITUDE = 3;
        private const float WAVELENGTH = 40;
        /** Between the round ends of the wave and the track */
        private const float GAP = 4;
        /** Seconds that the wave takes to move by its length */
        private const double PERIOD = 1;

        private Gtk.Box track = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private Adw.SpringAnimation value_animation;
        private Adw.TimedAnimation amplitude_animation;
        private uint tick_id = 0;
        private bool is_set = false;
        private double target = 0;

        public double fraction { get; set; default = 0; }
        /** From flat to the full height of the wave */
        public double amplitude { get; set; default = 0; }

        static construct {
            set_css_name ("wavyprogress");
            set_accessible_role (Gtk.AccessibleRole.PROGRESS_BAR);
        }

        construct {
            track.add_css_class ("track");
            track.set_parent (this);

            value_animation = new Adw.SpringAnimation (
                this, 0, 0, new Adw.SpringParams (1, 1, 300),
                new Adw.PropertyAnimationTarget (this, "fraction"));
            value_animation.set_epsilon (0.0005);
            amplitude_animation = new Adw.TimedAnimation (
                this, 0, 0, 500, new Adw.PropertyAnimationTarget (this, "amplitude"));

            notify["fraction"].connect (queue_draw);
            notify["amplitude"].connect (queue_draw);
            notify["amplitude"].connect (update_tick);
            map.connect (update_tick);
            unmap.connect (update_tick);
        }

        /** Only asks for frames while there is a wave to move */
        private void update_tick () {
            bool moves = get_mapped () && amplitude > 0 && Adw.get_enable_animations (this);
            if (moves && tick_id == 0) {
                tick_id = add_tick_callback (() => {
                    queue_draw ();
                    return Source.CONTINUE;
                });
            } else if (!moves && tick_id != 0) {
                remove_tick_callback (tick_id);
                tick_id = 0;
            }
        }

        public override void dispose () {
            track.unparent ();
            base.dispose ();
        }

        /** Moves to the value, or starts with it if it is the first one */
        public void set_value (double value) {
            value = value.clamp (0, 1);
            // The wave is flat near both ends, as there is no room for it
            double wave = value > 0.1 && value < 0.95 ? 1 : 0;
            if (!is_set) {
                is_set = true;
                target = fraction = value;
                amplitude = wave;
            } else if (value != target) {
                target = value;
                value_animation.set_value_from (fraction);
                value_animation.set_value_to (value);
                value_animation.play ();
                amplitude_animation.set_value_from (amplitude);
                amplitude_animation.set_value_to (wave);
                amplitude_animation.play ();
            }
            update_property (Gtk.AccessibleProperty.VALUE_NOW, value * 100, -1);
        }

        protected override void measure (Gtk.Orientation orientation, int for_size,
                                         out int minimum, out int natural,
                                         out int minimum_baseline, out int natural_baseline) {
            minimum_baseline = natural_baseline = -1;
            if (orientation == Gtk.Orientation.HORIZONTAL) {
                minimum = natural = (int) WAVELENGTH;
            } else {
                minimum = natural = (int) (2 * AMPLITUDE + THICKNESS);
            }
        }

        protected override void size_allocate (int width, int height, int baseline) {
            track.allocate (width, height, baseline, null);
        }

        private float wave_height (float x, double phase) {
            return (float) (amplitude * AMPLITUDE
                            * Math.sin (2 * Math.PI * (x / WAVELENGTH - phase)));
        }

        protected override void snapshot (Gtk.Snapshot snapshot) {
            float width = get_width ();
            float middle = get_height () / 2.0f;
            // Lines are longer than their path by their round ends
            float cap = THICKNESS / 2;
            float start = cap;
            float end = width - cap;
            float value = (float) fraction.clamp (0, 1);
            float head = start + (end - start) * value;
            Gdk.RGBA color = get_color ();

            var stroke = new Gsk.Stroke (THICKNESS);
            stroke.set_line_cap (Gsk.LineCap.ROUND);
            stroke.set_line_join (Gsk.LineJoin.ROUND);

            float rest = value > 0 ? head + THICKNESS + GAP : start;
            if (rest <= end) {
                var line = new Gsk.PathBuilder ();
                line.move_to (rest, middle);
                line.line_to (end, middle);
                snapshot.append_stroke (line.to_path (), stroke, track.get_color ());

                var stop = new Gsk.PathBuilder ();
                stop.add_circle (Graphene.Point ().init (end, middle), STOP / 2);
                snapshot.append_fill (stop.to_path (), Gsk.FillRule.WINDING, color);
            }

            if (value <= 0) {
                return;
            }
            double phase = 0;
            unowned Gdk.FrameClock ?clock = get_frame_clock ();
            if (clock != null && Adw.get_enable_animations (this)) {
                double seconds = clock.get_frame_time () / 1000000.0;
                phase = Math.fmod (seconds / PERIOD, 1);
            }
            var wave = new Gsk.PathBuilder ();
            float x = start;
            wave.move_to (x, middle - wave_height (x, phase));
            // Without any length, not even the round ends would show
            head = float.max (head, start + 0.01f);
            while (x < head) {
                x = float.min (x + 1, head);
                wave.line_to (x, middle - wave_height (x, phase));
            }
            snapshot.append_stroke (wave.to_path (), stroke, color);
        }
    }
}
