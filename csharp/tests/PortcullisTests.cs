using Xunit;
using Portcullis;

namespace Portcullis.Tests
{
    public class GetPortTests
    {
        [Theory]
        [InlineData("", 9865)]
        [InlineData("/", 5905)]
        [InlineData("/tmp", 3897)]
        [InlineData("/home/user/project", 6709)]
        [InlineData("/home/user/api", 5852)]
        [InlineData("/home/user/web", 5471)]
        [InlineData("/app", 6125)]
        [InlineData("/workspace/frontend", 9080)]
        [InlineData("/workspace/backend", 3097)]
        public void DefaultRange(string dir, int expected)
        {
            Assert.Equal(expected, Port.GetPort(dir));
        }

        [Fact]
        public void CustomRange()
        {
            Assert.Equal(4897, Port.GetPort("/tmp", min: 4000, max: 4999));
        }

        [Fact]
        public void NullDirUsesCurrentDirectory()
        {
            int port = Port.GetPort(null);
            Assert.InRange(port, 3000, 9999);
        }
    }
}
