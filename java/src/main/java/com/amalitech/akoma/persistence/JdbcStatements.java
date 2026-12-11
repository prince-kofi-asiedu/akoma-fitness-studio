package com.amalitech.akoma.persistence;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import javax.sql.DataSource;

public final class JdbcStatements {

    // Without a limit the driver waits forever, so a query stuck behind a lock would hang the caller.
    static final int DEFAULT_QUERY_TIMEOUT_SECONDS = 5;

    private final DataSource dataSource;
    private final int queryTimeoutSeconds;

    public JdbcStatements(DataSource dataSource) {
        this(dataSource, DEFAULT_QUERY_TIMEOUT_SECONDS);
    }

    public JdbcStatements(DataSource dataSource, int queryTimeoutSeconds) {
        this.dataSource = dataSource;
        this.queryTimeoutSeconds = queryTimeoutSeconds;
    }

    public <T> List<T> query(String sql, Binder binder, RowMapper<T> mapper, String failure) {
        try (Connection connection = dataSource.getConnection();
                PreparedStatement statement = connection.prepareStatement(sql)) {
            prepare(statement, binder);
            try (ResultSet rows = statement.executeQuery()) {
                List<T> results = new ArrayList<>();
                while (rows.next()) {
                    results.add(mapper.map(rows));
                }
                return results;
            }
        } catch (SQLException e) {
            throw new DataAccessException(failure, e);
        }
    }

    public int update(String sql, Binder binder, String failure) {
        try (Connection connection = dataSource.getConnection();
                PreparedStatement statement = connection.prepareStatement(sql)) {
            prepare(statement, binder);
            return statement.executeUpdate();
        } catch (SQLException e) {
            throw new DataAccessException(failure, e);
        }
    }

    private void prepare(PreparedStatement statement, Binder binder) throws SQLException {
        statement.setQueryTimeout(queryTimeoutSeconds);
        binder.bind(statement);
    }

    @FunctionalInterface
    public interface Binder {

        void bind(PreparedStatement statement) throws SQLException;
    }

    @FunctionalInterface
    public interface RowMapper<T> {

        T map(ResultSet row) throws SQLException;
    }
}
