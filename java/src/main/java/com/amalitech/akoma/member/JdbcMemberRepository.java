package com.amalitech.akoma.member;

import com.amalitech.akoma.persistence.JdbcStatements;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.Optional;
import javax.sql.DataSource;

public final class JdbcMemberRepository implements MemberRepository {

    private static final String INSERT = """
            INSERT INTO akoma.member
                (member_name, member_email, member_phone, current_plan, member_notes)
            VALUES (?, ?, ?, ?, ?)
            RETURNING member_id, member_name, member_email, member_phone, current_plan,
                member_notes""";
    private static final String SELECT_BY_ID = """
            SELECT member_id, member_name, member_email, member_phone, current_plan, member_notes
            FROM akoma.member
            WHERE member_id = ?""";
    private static final String SELECT_ALL = """
            SELECT member_id, member_name, member_email, member_phone, current_plan, member_notes
            FROM akoma.member
            ORDER BY member_id""";
    private static final String UPDATE = """
            UPDATE akoma.member
            SET member_name = ?, member_email = ?, member_phone = ?, current_plan = ?,
                member_notes = ?
            WHERE member_id = ?""";
    private static final String DELETE = "DELETE FROM akoma.member WHERE member_id = ?";
    private static final int ID_AFTER_DETAILS = 6;

    private final JdbcStatements statements;

    public JdbcMemberRepository(DataSource dataSource) {
        this.statements = new JdbcStatements(dataSource);
    }

    @Override
    public Member create(MemberDetails details) {
        return statements.query(INSERT, statement -> bindDetails(statement, details),
                this::toMember, "Could not create member").getFirst();
    }

    @Override
    public Optional<Member> findById(int id) {
        return statements.query(SELECT_BY_ID, statement -> statement.setInt(1, id),
                this::toMember, "Could not find member " + id).stream().findFirst();
    }

    @Override
    public List<Member> findAll() {
        return statements.query(SELECT_ALL, statement -> { }, this::toMember,
                "Could not list members");
    }

    @Override
    public boolean update(Member member) {
        return statements.update(UPDATE, statement -> {
            bindDetails(statement, member.details());
            statement.setInt(ID_AFTER_DETAILS, member.id());
        }, "Could not update member " + member.id()) == 1;
    }

    @Override
    public boolean delete(int id) {
        return statements.update(DELETE, statement -> statement.setInt(1, id),
                "Could not delete member " + id) == 1;
    }

    private void bindDetails(PreparedStatement statement, MemberDetails details)
            throws SQLException {
        statement.setString(1, details.name());
        statement.setString(2, details.email());
        statement.setString(3, details.phone());
        statement.setInt(4, details.currentPlanId());
        statement.setString(5, details.notes());
    }

    private Member toMember(ResultSet row) throws SQLException {
        MemberDetails details = new MemberDetails(
                row.getString("member_name"),
                row.getString("member_email"),
                row.getString("member_phone"),
                row.getInt("current_plan"),
                row.getString("member_notes"));
        return new Member(row.getInt("member_id"), details);
    }
}
