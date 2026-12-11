package com.amalitech.akoma;

import java.io.IOException;
import java.nio.file.Path;
import javax.sql.DataSource;
import org.postgresql.ds.PGSimpleDataSource;
import org.testcontainers.containers.Container.ExecResult;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.MountableFile;

public final class TestDatabase {

    private static final Path SCHEMA = Path.of("..", "sql", "schema", "01_schema.sql");
    private static final String SCHEMA_IN_CONTAINER = "/schema.sql";
    private static final PostgreSQLContainer POSTGRES = start();

    private TestDatabase() {
    }

    public static DataSource dataSource() {
        PGSimpleDataSource dataSource = new PGSimpleDataSource();
        dataSource.setURL(POSTGRES.getJdbcUrl());
        dataSource.setUser(POSTGRES.getUsername());
        dataSource.setPassword(POSTGRES.getPassword());
        return dataSource;
    }

    public static DataSource unreachableDataSource() {
        PGSimpleDataSource dataSource = new PGSimpleDataSource();
        dataSource.setURL("jdbc:postgresql://localhost:1/unreachable");
        return dataSource;
    }

    public static void resetSchema() {
        try {
            ExecResult result = POSTGRES.execInContainer("psql", "-v", "ON_ERROR_STOP=1",
                    "-U", POSTGRES.getUsername(), "-d", POSTGRES.getDatabaseName(),
                    "-q", "-f", SCHEMA_IN_CONTAINER);
            if (result.getExitCode() != 0) {
                throw new IllegalStateException("Schema failed to load: " + result.getStderr());
            }
        } catch (IOException e) {
            throw new IllegalStateException("Could not run psql in the test container", e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Interrupted while loading the schema", e);
        }
    }

    private static PostgreSQLContainer start() {
        PostgreSQLContainer container = new PostgreSQLContainer("postgres:17")
                .withCopyFileToContainer(MountableFile.forHostPath(SCHEMA), SCHEMA_IN_CONTAINER);
        container.start();
        return container;
    }
}
