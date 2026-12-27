namespace SwayNotificationCenter {
    /**
     * Cuts its child into the shape which CSS draws as the background of the
     * "image-mask" node, e.g. `background: url("cookie.svg") center / contain no-repeat;`
     */
    public class ImageMask : Gtk.Widget, Gtk.Buildable {
        private Gtk.Box mask = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
        private unowned Gtk.Image ?image = null;

        /** Without it, the child is drawn as is */
        public bool masked { get; set; default = false; }

        static construct {
            set_css_name ("imagemask");
        }

        construct {
            set_layout_manager (new Gtk.BinLayout ());
            mask.add_css_class ("image-mask");
            mask.set_parent (this);
            notify["masked"].connect (queue_draw);
        }

        public void add_child (Gtk.Builder builder, Object child, string ?type) {
            image = child as Gtk.Image;
            image.set_parent (this);
        }

        public override void dispose () {
            for (unowned Gtk.Widget ?child = get_first_child ();
                 child != null;
                 child = get_first_child ()) {
                child.unparent ();
            }
            base.dispose ();
        }

        protected override void snapshot (Gtk.Snapshot snapshot) {
            if (!masked || image.paintable == null) {
                snapshot_child (image, snapshot);
                return;
            }

            // Fill the whole shape, also if the image is not a square
            float width = get_width (), height = get_height ();
            double ratio = image.paintable.get_intrinsic_aspect_ratio ();
            float scale = ratio > 0 ? (float) double.max (ratio, 1 / ratio) : 1;

            snapshot.push_mask (Gsk.MaskMode.ALPHA);
            snapshot_child (mask, snapshot);
            snapshot.pop ();
            snapshot.translate (Graphene.Point ().init (width / 2, height / 2));
            snapshot.scale (scale, scale);
            snapshot.translate (Graphene.Point ().init (-width / 2, -height / 2));
            snapshot_child (image, snapshot);
            snapshot.pop ();
        }
    }
}
