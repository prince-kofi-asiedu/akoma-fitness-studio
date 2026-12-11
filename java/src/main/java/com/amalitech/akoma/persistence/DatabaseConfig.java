package com.amalitech.akoma.persistence;

import java.util.function.Function;
import javax.sql.DataSource;
import org.postgresql.ds.PGSimpleDataSource;

public record DatabaseConfig(String url, String user, String password) {

    public static DatabaseConfig from(Function<String, String> settings) {
        return new DatabaseConfig(
                require(settings, "AKOMA_DB_URL"),
                require(settings, "AKOMA_DB_USER"),
                require(settings, "AKOMA_DB_PASSWORD"));
    }

    private static String require(Function<String, String> settings, String name) {
        String value = settings.apply(name);
        if (value == null || value.isBlank()) {
            throw new IllegalStateException(name + " is not set; copy .env.example to .env");
        }
        return value;
    }

    public DataSource dataSource() {
        PGSimpleDataSource dataSource = new PGSimpleDataSource();
        dataSource.setURL(url);
        dataSource.setUser(user);
        dataSource.setPassword(password);
        return dataSource;
    }

    // A record's default toString would print the password in logs and assertion failures.
    @Override
    public String toString() {
        return "DatabaseConfig[url=" + url + ", user=" + user + ", password=***]";
    }
}
