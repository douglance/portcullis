package portcullis

import (
	"crypto/sha1"
	"encoding/hex"
)

// GetPort returns a deterministic port for the given directory string
// using the default range 3000-9999.
func GetPort(dir string) int {
	return GetPortWithRange(dir, 3000, 9999)
}

// GetPortWithRange returns a deterministic port for the given directory string
// within the specified [min, max] range.
func GetPortWithRange(dir string, min, max int) int {
	hash := sha1.Sum([]byte(dir))
	hexStr := hex.EncodeToString(hash[:])
	// Parse first 4 hex characters as uint16.
	var val int
	for _, c := range hexStr[:4] {
		val <<= 4
		switch {
		case c >= '0' && c <= '9':
			val |= int(c - '0')
		case c >= 'a' && c <= 'f':
			val |= int(c-'a') + 10
		}
	}
	return (val%(max-min+1)) + min
}
