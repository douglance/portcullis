package io.github.douglance.portcullis;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.api.Test;

class PortcullisTest {

    @ParameterizedTest
    @CsvSource({
        "'',                   9865",
        "/,                    5905",
        "/tmp,                 3897",
        "/home/user/project,   6709",
        "/home/user/api,       5852",
        "/home/user/web,       5471",
        "/app,                 6125",
        "/workspace/frontend,  9080",
        "/workspace/backend,   3097",
    })
    void defaultRange(String dir, int expected) {
        assertEquals(expected, Portcullis.getPort(dir));
    }

    @Test
    void customRange() {
        assertEquals(4897, Portcullis.getPort("/tmp", 4000, 4999));
    }
}
