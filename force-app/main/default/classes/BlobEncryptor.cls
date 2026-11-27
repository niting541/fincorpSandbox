public class BlobEncryptor {
    
    public static Blob encryptBlobWithPassword(Blob inputBlob, String password) {
        // Derive a key from password
        Blob derivedKey = Crypto.generateDigest('SHA-256', Blob.valueOf(password));
 
        // Encrypt using AES-256
        Blob encrypted = Crypto.encryptWithManagedIV('AES256', derivedKey, inputBlob);
 
        return encrypted;
    }
 
    public static Blob decryptBlobWithPassword(Blob encryptedBlob, String password) {
        // Derive the same key from password
        Blob derivedKey = Crypto.generateDigest('SHA-256', Blob.valueOf(password));
 
        // Decrypt using AES-256
        Blob decrypted = Crypto.decryptWithManagedIV('AES256', derivedKey, encryptedBlob);
 
        return decrypted;
    }

}