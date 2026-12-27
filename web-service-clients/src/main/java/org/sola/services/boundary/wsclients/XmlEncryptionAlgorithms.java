package org.sola.services.boundary.wsclients;

import java.lang.reflect.Constructor;
import java.lang.reflect.Method;
import java.util.logging.Level;
import java.util.logging.Logger;

/**
 * Lets Metro 2.3 encrypt messages on recent JDK 8 releases.
 * <p>
 * Metro looks up encryption algorithms in the XML security library inside the
 * JDK. Some JDK 8 releases only list signature algorithms there, and calls to
 * the web services then fail with "Unable to Generate Symmetric Key". This adds
 * the missing entries. It does nothing when the JDK already has them.
 */
final class XmlEncryptionAlgorithms {

    private static final String MAPPER =
            "com.sun.org.apache.xml.internal.security.algorithms.JCEMapper";
    private static final String XENC = "http://www.w3.org/2001/04/xmlenc#";

    // URI suffix, key algorithm, JCE name, type, key length, IV length
    private static final Object[][] ALGORITHMS = {
        {"tripledes-cbc", "DESede", "DESede/CBC/ISO10126Padding", "BlockEncryption", 192, 64},
        {"aes128-cbc", "AES", "AES/CBC/ISO10126Padding", "BlockEncryption", 128, 128},
        {"aes192-cbc", "AES", "AES/CBC/ISO10126Padding", "BlockEncryption", 192, 128},
        {"aes256-cbc", "AES", "AES/CBC/ISO10126Padding", "BlockEncryption", 256, 128},
        {"rsa-1_5", "RSA", "RSA/ECB/PKCS1Padding", "KeyTransport", 0, 0},
        {"rsa-oaep-mgf1p", "RSA", "RSA/ECB/OAEPPadding", "KeyTransport", 0, 0},
        {"kw-tripledes", "DESede", "DESedeWrap", "SymmetricKeyWrap", 192, 0},
        {"kw-aes128", "AES", "AESWrap", "SymmetricKeyWrap", 128, 0},
        {"kw-aes192", "AES", "AESWrap", "SymmetricKeyWrap", 192, 0},
        {"kw-aes256", "AES", "AESWrap", "SymmetricKeyWrap", 256, 0}
    };

    private XmlEncryptionAlgorithms() {
    }

    static void register() {
        try {
            // Reflection, because javac hides the JDK's internal packages
            Class<?> mapper = Class.forName(MAPPER);
            Method lookup = mapper.getMethod("getJCEKeyAlgorithmFromURI", String.class);
            Class<?> algorithm = Class.forName(MAPPER + "$Algorithm");
            Method register = mapper.getMethod("register", String.class, algorithm);
            Constructor<?> create = algorithm.getConstructor(String.class, String.class,
                    String.class, int.class, int.class);
            for (Object[] a : ALGORITHMS) {
                String uri = XENC + a[0];
                if (lookup.invoke(null, uri) == null) {
                    register.invoke(null, uri, create.newInstance(a[1], a[2], a[3], a[4], a[5]));
                }
            }
        } catch (Exception ex) {
            Logger.getLogger(XmlEncryptionAlgorithms.class.getName()).log(Level.WARNING,
                    "Could not register XML encryption algorithms", ex);
        }
    }
}
