namespace SwayNotificationCenter {
    /**
     * Finds the color that an image stands for: the hue that most of its
     * colorful pixels share, or a gray if it hardly has any. An average of all
     * pixels would be a muddy brown for most images.
     */
    public class ImageColor {
        private const int SIZE = 32;
        private const int N_HUES = 24;
        /** Pixels with less chroma count as gray */
        private const double MIN_CHROMA = 0.03;
        /** So much chroma per pixel has to share a hue */
        private const double MIN_SHARE = 0.006;

        private struct Lab {
            double weight;
            double l;
            double a;
            double b;

            public void add (Lab other, double factor) {
                weight += factor * other.weight;
                l += factor * other.l;
                a += factor * other.a;
                b += factor * other.b;
            }

            public string to_hex (double weight) {
                double l_ = Math.pow (
                    (l + 0.3963377774 * a + 0.2158037573 * b) / weight, 3);
                double m_ = Math.pow (
                    (l - 0.1055613458 * a - 0.0638541728 * b) / weight, 3);
                double s_ = Math.pow (
                    (l - 0.0894841775 * a - 1.2914855480 * b) / weight, 3);
                return "#%02x%02x%02x".printf (
                    encode (4.0767416621 * l_ - 3.3077115913 * m_ + 0.2309699292 * s_),
                    encode (-1.2684380046 * l_ + 2.6097574011 * m_ - 0.3413193965 * s_),
                    encode (-0.0041960863 * l_ - 0.7034186147 * m_ + 1.7076147010 * s_));
            }
        }

        private ImageColor () {}

        private static double decode (uint8 value) {
            double v = value / 255.0;
            return v <= 0.04045 ? v / 12.92 : Math.pow ((v + 0.055) / 1.055, 2.4);
        }

        private static uint encode (double value) {
            double v = value.clamp (0, 1);
            v = v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow (v, 1 / 2.4) - 0.055;
            return (uint) Math.round (v * 255);
        }

        /** sRGB to OKLab, where all hues look equally light and colorful */
        private static Lab to_lab (uint8 red, uint8 green, uint8 blue) {
            double r = decode (red), g = decode (green), b = decode (blue);
            double l = Math.cbrt (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
            double m = Math.cbrt (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
            double s = Math.cbrt (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
            return Lab () {
                       weight = 1,
                       l = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
                       a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
                       b = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
            };
        }

        /** As "#rrggbb" */
        public static string get_hex (Gdk.Pixbuf image) {
            Gdk.Pixbuf pixbuf = image.scale_simple (SIZE, SIZE, Gdk.InterpType.BILINEAR);
            unowned uint8[] pixels = pixbuf.get_pixels ();

            Lab all = Lab ();
            Lab hues[N_HUES] = {};
            for (int y = 0; y < SIZE; y++) {
                for (int x = 0; x < SIZE; x++) {
                    int i = y * pixbuf.rowstride + x * pixbuf.n_channels;
                    if (pixbuf.has_alpha && pixels[i + 3] < 128) {
                        continue;
                    }
                    Lab color = to_lab (pixels[i], pixels[i + 1], pixels[i + 2]);
                    all.add (color, 1);
                    double chroma = Math.hypot (color.a, color.b);
                    if (chroma >= MIN_CHROMA) {
                        double turn = Math.atan2 (color.b, color.a) / (2 * Math.PI) + 1;
                        hues[(int) (turn * N_HUES) % N_HUES].add (color, chroma);
                    }
                }
            }

            // A color can lie between two hues
            Lab best = Lab ();
            for (int i = 0; i < N_HUES; i++) {
                Lab hue = hues[i];
                hue.add (hues[(i + 1) % N_HUES], 0.5);
                hue.add (hues[(i + N_HUES - 1) % N_HUES], 0.5);
                if (hue.weight > best.weight) {
                    best = hue;
                }
            }
            if (best.weight > MIN_SHARE * all.weight) {
                return best.to_hex (best.weight);
            }
            all.a = all.b = 0;
            return all.to_hex (double.max (all.weight, 1));
        }
    }
}
