package io.github.douglance.portcullis;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;

public final class Portcullis {

    private static final int DEFAULT_MIN = 3000;
    private static final int DEFAULT_MAX = 9999;

    private Portcullis() {}

    public static int getPort(String dir) {
        return getPort(dir, DEFAULT_MIN, DEFAULT_MAX);
    }

    public static int getPort(String dir, int min, int max) {
        byte[] hash = sha1(dir.getBytes(StandardCharsets.UTF_8));
        String hex = String.format("%02x%02x", hash[0], hash[1]);
        int value = Integer.parseInt(hex.substring(0, 4), 16);
        return (value % (max - min + 1)) + min;
    }

    private static byte[] sha1(byte[] data) {
        try {
            return MessageDigest.getInstance("SHA-1").digest(data);
        } catch (NoSuchAlgorithmException e) {
            throw new RuntimeException("SHA-1 not available", e);
        }
    }
}
