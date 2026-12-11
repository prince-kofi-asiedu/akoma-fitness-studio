package com.amalitech.akoma;

import com.amalitech.akoma.member.JdbcMemberRepository;
import com.amalitech.akoma.persistence.DatabaseConfig;
import com.amalitech.akoma.plan.JdbcPlanRepository;
import io.github.cdimascio.dotenv.Dotenv;
import javax.sql.DataSource;

public final class Main {

    private Main() {
    }

    public static void main(String[] args) {
        Dotenv dotenv = Dotenv.configure().ignoreIfMissing().load();
        DataSource dataSource = DatabaseConfig.from(dotenv::get).dataSource();
        new AkomaDemo(new JdbcPlanRepository(dataSource), new JdbcMemberRepository(dataSource),
                System.out).run();
    }
}
