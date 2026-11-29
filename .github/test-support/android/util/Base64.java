package android.util;

/** JVM test adapter for the URL-safe, unpadded Base64 used by Pairing. */
public final class Base64 {
    public static final int NO_PADDING = 1;
    public static final int NO_WRAP = 2;
    public static final int URL_SAFE = 8;
    private static final int PAIRING_FLAGS = NO_PADDING | NO_WRAP | URL_SAFE;

    private Base64() {}

    public static String encodeToString(byte[] input, int flags) {
        checkFlags(flags);
        return java.util.Base64.getUrlEncoder().withoutPadding().encodeToString(input);
    }

    public static byte[] decode(String input, int flags) {
        checkFlags(flags);
        return java.util.Base64.getUrlDecoder().decode(input);
    }

    private static void checkFlags(int flags) {
        if (flags != PAIRING_FLAGS) throw new IllegalArgumentException("Unsupported Base64 flags");
    }
}
