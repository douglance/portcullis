use sha1::{Digest, Sha1};

/// Returns a deterministic port for the given directory string using the default range 3000..=9999.
pub fn get_port(dir: &str) -> u16 {
    get_port_with_range(dir, 3000, 9999)
}

/// Returns a deterministic port for the given directory string within `[min, max]`.
///
/// Algorithm: SHA-1 hash the directory (UTF-8 bytes), take the first 2 bytes of the digest
/// as a big-endian `u16`, then compute `(value as u32 % (max - min + 1)) + min`.
pub fn get_port_with_range(dir: &str, min: u16, max: u16) -> u16 {
    let hash = Sha1::digest(dir.as_bytes());
    let value = u16::from_be_bytes([hash[0], hash[1]]);
    let range = (max - min + 1) as u32;
    (value as u32 % range + min as u32) as u16
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_default_range() {
        let cases: &[(&str, u16)] = &[
            ("", 9865),
            ("/", 5905),
            ("/tmp", 3897),
            ("/home/user/project", 6709),
            ("/home/user/api", 5852),
            ("/home/user/web", 5471),
            ("/app", 6125),
            ("/workspace/frontend", 9080),
            ("/workspace/backend", 3097),
        ];
        for &(dir, expected) in cases {
            assert_eq!(get_port(dir), expected, "failed for dir={dir:?}");
        }
    }

    #[test]
    fn test_custom_range() {
        assert_eq!(get_port_with_range("/tmp", 4000, 4999), 4897);
    }
}
