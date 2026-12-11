package com.amalitech.akoma.persistence;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.amalitech.akoma.TestDatabase;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.Map;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.postgresql.ds.PGSimpleDataSource;

class DatabaseConfigTest {

    private static final int VALIDATION_TIMEOUT_SECONDS = 5;
    private static final Map<String, String> SETTINGS = Map.of(
            "AKOMA_DB_URL", "jdbc:postgresql://db:5432/akoma",
            "AKOMA_DB_USER", "akoma_app",
            "AKOMA_DB_PASSWORD", "secret");

    @Test
    void readsEachSettingByName() {
        assertEquals(new DatabaseConfig("jdbc:postgresql://db:5432/akoma", "akoma_app", "secret"),
                DatabaseConfig.from(SETTINGS::get));
    }

    @Test
    void refusesAMissingSetting() {
        Map<String, String> noPassword = Map.of(
                "AKOMA_DB_URL", "jdbc:postgresql://db:5432/akoma",
                "AKOMA_DB_USER", "akoma_app");

        assertThrows(IllegalStateException.class, () -> DatabaseConfig.from(noPassword::get));
    }

    @ParameterizedTest
    @ValueSource(strings = {"", "   "})
    void refusesABlankSetting(String blank) {
        assertThrows(IllegalStateException.class,
                () -> DatabaseConfig.from(name -> name.equals("AKOMA_DB_USER")
                        ? blank : SETTINGS.get(name)));
    }

    @Test
    void toStringHidesThePassword() {
        assertFalse(DatabaseConfig.from(SETTINGS::get).toString().contains("secret"));
    }

    @Test
    void dataSourceConnectsWithTheConfiguredLogin() throws SQLException {
        PGSimpleDataSource testDatabase = (PGSimpleDataSource) TestDatabase.dataSource();
        DataSource dataSource = new DatabaseConfig(testDatabase.getURL(),
                testDatabase.getUser(), testDatabase.getPassword()).dataSource();

        try (Connection connection = dataSource.getConnection()) {
            assertTrue(connection.isValid(VALIDATION_TIMEOUT_SECONDS));
        }
    }
}
