using System.IO;
using System.Security.Cryptography;
using System.Text;

namespace Portcullis
{
    public static class Port
    {
        public static int GetPort(string dir = null, int min = 3000, int max = 9999)
        {
            if (dir == null)
                dir = Directory.GetCurrentDirectory();

            byte[] bytes = Encoding.UTF8.GetBytes(dir);

            using (var sha1 = SHA1.Create())
            {
                byte[] hash = sha1.ComputeHash(bytes);
                string hex = hash[0].ToString("x2") + hash[1].ToString("x2");
                int value = int.Parse(hex, System.Globalization.NumberStyles.HexNumber);
                return (value % (max - min + 1)) + min;
            }
        }
    }
}
