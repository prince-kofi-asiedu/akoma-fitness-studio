package com.amalitech.akoma;

import java.io.IOException;
import java.nio.file.Path;
import javax.sql.DataSource;
import org.postgresql.ds.PGSimpleDataSource;
import org.testcontainers.containers.Container.ExecResult;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.MountableFile;

public final class TestDatabase {

    private static final Path SQL = Path.of("..", "sql");
    private static final String SCHEMA = "schema/01_schema.sql";
    private static final String SEED = "seed/02_seed.sql";
    private static final String ANALYTICS = "schema/03_pseudonymised_analytics.sql";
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
        runSqlFile(SCHEMA);
    }

    public static void loadSeed() {
        runSqlFile(SEED);
    }

    public static void loadAnalytics() {
        runSqlFile(ANALYTICS);
    }

    private static void runSqlFile(String file) {
        try {
            ExecResult result = POSTGRES.execInContainer("psql", "-v", "ON_ERROR_STOP=1",
                    "-U", POSTGRES.getUsername(), "-d", POSTGRES.getDatabaseName(),
                    "-q", "-f", inContainer(file));
            if (result.getExitCode() != 0) {
                throw new IllegalStateException(file + " failed to load: " + result.getStderr());
            }
        } catch (IOException e) {
            throw new IllegalStateException("Could not run psql in the test container", e);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Interrupted while loading " + file, e);
        }
    }

    private static String inContainer(String file) {
        return "/sql/" + file;
    }

    private static PostgreSQLContainer start() {
        PostgreSQLContainer container = new PostgreSQLContainer("postgres:17");
        for (String file : new String[] {SCHEMA, SEED, ANALYTICS}) {
            container.withCopyFileToContainer(MountableFile.forHostPath(SQL.resolve(file)), inContainer(file));
        }
        container.start();
        return container;
    }
}
