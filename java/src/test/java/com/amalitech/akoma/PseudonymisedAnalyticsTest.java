package com.amalitech.akoma;

import static org.junit.jupiter.api.Assertions.assertAll;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.TreeSet;
import javax.sql.DataSource;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

class PseudonymisedAnalyticsTest {

    private static final String PERMISSION_DENIED = "42501";
    private static final Path SQL_FOLDER = Path.of("..", "sql");

    private final DataSource database = TestDatabase.dataSource();

    @BeforeEach
    void loadSeededAnalytics() {
        TestDatabase.resetSchema();
        TestDatabase.loadSeed();
        TestDatabase.loadAnalytics();
    }

    @ParameterizedTest
    @ValueSource(strings = {"akoma.member", "akoma.class_booking"})
    void analystCannotReadTheIdentifyingTables(String table) {
        SQLException error = assertThrows(SQLException.class,
                () -> rowsAsAnalyst("SELECT * FROM " + table));

        assertEquals(PERMISSION_DENIED, error.getSQLState());
    }

    @Test
    void analyticsViewsHoldNoMemberIdentity() throws SQLException {
        List<String> identities = firstColumn(rows("""
                SELECT unnest(array[member_name, member_email, member_phone, member_notes])
                FROM akoma.member""")).stream().filter(value -> value != null).toList();
        List<String> analyticsRows = new ArrayList<>();
        for (String view : List.of("member", "session", "booking")) {
            analyticsRows.addAll(firstColumn(
                    rowsAsAnalyst("SELECT v::text FROM akoma_analytics." + view + " v")));
        }

        assertAll(identities.stream().map(identity -> () -> assertFalse(
                analyticsRows.stream().anyMatch(row -> row.contains(identity)),
                "An analytics row contains " + identity)));
    }

    @Test
    void ownerResolvesTheAnalystsLapsedMembersToTheSameMembersAsQ3() throws Exception {
        List<List<List<String>>> results = runFile("analytics/a1_lapsed_members_pseudonymised.sql");
        List<List<String>> analystView = results.get(0);
        List<List<String>> ownerView = results.get(1);
        List<List<String>> q3 = runFile("queries/q3_non_attending_members.sql").get(0);

        assertAll(
                () -> assertEquals(sorted(firstColumn(analystView)), sorted(firstColumn(ownerView))),
                () -> assertEquals(sorted(column(q3, 0)), sorted(column(ownerView, 1))));
    }

    @Test
    void reloadingTheAnalyticsKeepsEveryPseudonym() throws SQLException {
        String pseudonyms = "SELECT pseudonym FROM akoma_analytics.member ORDER BY pseudonym";
        List<List<String>> before = rowsAsAnalyst(pseudonyms);

        TestDatabase.loadAnalytics();

        assertEquals(before, rowsAsAnalyst(pseudonyms));
    }

    private List<List<String>> rowsAsAnalyst(String sql) throws SQLException {
        try (Connection connection = database.getConnection();
             Statement statement = connection.createStatement()) {
            statement.execute("SET ROLE akoma_analyst");
            try (ResultSet rows = statement.executeQuery(sql)) {
                return read(rows);
            }
        }
    }

    private List<List<String>> rows(String sql) throws SQLException {
        try (Connection connection = database.getConnection();
             Statement statement = connection.createStatement();
             ResultSet rows = statement.executeQuery(sql)) {
            return read(rows);
        }
    }

    private List<List<List<String>>> runFile(String file) throws SQLException, IOException {
        List<List<List<String>>> results = new ArrayList<>();
        try (Connection connection = database.getConnection();
             Statement statement = connection.createStatement()) {
            boolean isResultSet = statement.execute(Files.readString(SQL_FOLDER.resolve(file)));
            while (isResultSet || statement.getUpdateCount() != -1) {
                if (isResultSet) {
                    try (ResultSet rows = statement.getResultSet()) {
                        results.add(read(rows));
                    }
                }
                isResultSet = statement.getMoreResults();
            }
        }
        return results;
    }

    private static List<List<String>> read(ResultSet rows) throws SQLException {
        int columns = rows.getMetaData().getColumnCount();
        List<List<String>> read = new ArrayList<>();
        while (rows.next()) {
            List<String> row = new ArrayList<>();
            for (int i = 1; i <= columns; i++) {
                row.add(rows.getString(i));
            }
            read.add(row);
        }
        return read;
    }

    private static List<String> firstColumn(List<List<String>> rows) {
        return column(rows, 0);
    }

    private static List<String> column(List<List<String>> rows, int index) {
        return rows.stream().map(row -> row.get(index)).toList();
    }

    private static Set<String> sorted(List<String> values) {
        return new TreeSet<>(values);
    }
}
