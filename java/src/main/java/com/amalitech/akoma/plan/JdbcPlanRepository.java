package com.amalitech.akoma.plan;

import com.amalitech.akoma.persistence.JdbcStatements;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.Optional;
import javax.sql.DataSource;

public final class JdbcPlanRepository implements PlanRepository {

    private static final String INSERT = """
            INSERT INTO akoma.plan (plan_name, price_ghs, billing)
            VALUES (?, ?, ?)
            RETURNING plan_id, plan_name, price_ghs, billing""";
    private static final String SELECT_BY_ID = """
            SELECT plan_id, plan_name, price_ghs, billing
            FROM akoma.plan
            WHERE plan_id = ?""";
    private static final String SELECT_ALL = """
            SELECT plan_id, plan_name, price_ghs, billing
            FROM akoma.plan
            ORDER BY plan_id""";
    private static final String UPDATE = """
            UPDATE akoma.plan
            SET plan_name = ?, price_ghs = ?, billing = ?
            WHERE plan_id = ?""";
    private static final String DELETE = "DELETE FROM akoma.plan WHERE plan_id = ?";
    private static final int ID_AFTER_DETAILS = 4;

    private final JdbcStatements statements;

    public JdbcPlanRepository(DataSource dataSource) {
        this.statements = new JdbcStatements(dataSource);
    }

    @Override
    public Plan create(PlanDetails details) {
        return statements.query(INSERT, statement -> bindDetails(statement, details),
                this::toPlan, "Could not create plan " + details.name()).getFirst();
    }

    @Override
    public Optional<Plan> findById(int id) {
        return statements.query(SELECT_BY_ID, statement -> statement.setInt(1, id),
                this::toPlan, "Could not find plan " + id).stream().findFirst();
    }

    @Override
    public List<Plan> findAll() {
        return statements.query(SELECT_ALL, statement -> { }, this::toPlan,
                "Could not list plans");
    }

    @Override
    public boolean update(Plan plan) {
        return statements.update(UPDATE, statement -> {
            bindDetails(statement, plan.details());
            statement.setInt(ID_AFTER_DETAILS, plan.id());
        }, "Could not update plan " + plan.id()) == 1;
    }

    @Override
    public boolean delete(int id) {
        return statements.update(DELETE, statement -> statement.setInt(1, id),
                "Could not delete plan " + id) == 1;
    }

    private void bindDetails(PreparedStatement statement, PlanDetails details)
            throws SQLException {
        statement.setString(1, details.name());
        statement.setBigDecimal(2, details.priceGhs());
        statement.setString(3, details.billing());
    }

    private Plan toPlan(ResultSet row) throws SQLException {
        PlanDetails details = new PlanDetails(
                row.getString("plan_name"),
                row.getBigDecimal("price_ghs"),
                row.getString("billing"));
        return new Plan(row.getInt("plan_id"), details);
    }
}
