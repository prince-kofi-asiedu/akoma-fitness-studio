package com.amalitech.akoma.persistence;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertInstanceOf;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTimeoutPreemptively;

import com.amalitech.akoma.TestDatabase;
import java.sql.SQLException;
import java.time.Duration;
import org.junit.jupiter.api.Test;

class JdbcStatementsTest {

    private static final int TIMEOUT_SECONDS = 1;
    private static final String QUERY_CANCELED = "57014";
    private static final String FAILURE = "Could not run the slow query";

    @Test
    void stopsAQueryThatRunsPastTheTimeout() {
        JdbcStatements statements = new JdbcStatements(TestDatabase.dataSource(), TIMEOUT_SECONDS);

        DataAccessException error = assertTimeoutPreemptively(Duration.ofSeconds(4),
                () -> assertThrows(DataAccessException.class, () -> statements.query(
                        "SELECT pg_sleep(5)", statement -> { }, row -> row.getObject(1), FAILURE)));

        assertEquals(FAILURE, error.getMessage());
        assertEquals(QUERY_CANCELED, assertInstanceOf(SQLException.class, error.getCause()).getSQLState());
    }
}
