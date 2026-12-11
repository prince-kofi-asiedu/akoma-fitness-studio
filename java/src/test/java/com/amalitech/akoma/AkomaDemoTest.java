package com.amalitech.akoma;

import static org.junit.jupiter.api.Assertions.assertAll;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.amalitech.akoma.member.JdbcMemberRepository;
import com.amalitech.akoma.member.MemberRepository;
import com.amalitech.akoma.plan.JdbcPlanRepository;
import com.amalitech.akoma.plan.Plan;
import com.amalitech.akoma.plan.PlanDetails;
import com.amalitech.akoma.plan.PlanRepository;
import java.io.ByteArrayOutputStream;
import java.io.PrintStream;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class AkomaDemoTest {

    private final PlanRepository plans = new JdbcPlanRepository(TestDatabase.dataSource());
    private final MemberRepository members = new JdbcMemberRepository(TestDatabase.dataSource());
    private final ByteArrayOutputStream printed = new ByteArrayOutputStream();

    @BeforeEach
    void startWithEmptyTables() {
        TestDatabase.resetSchema();
    }

    @Test
    void reportsTheDatabaseRefusingToDeleteAPlanInUse() {
        runDemo();

        assertTrue(printed().contains("Could not delete plan"), printed());
    }

    @Test
    void leavesNoRowsBehind() {
        runDemo();

        assertAll(
                () -> assertEquals(List.of(), plans.findAll()),
                () -> assertEquals(List.of(), members.findAll()));
    }

    @Test
    void canRunTwiceOnTheSameDatabase() {
        runDemo();
        runDemo();

        assertAll(
                () -> assertEquals(List.of(), plans.findAll()),
                () -> assertEquals(List.of(), members.findAll()));
    }

    @Test
    void reportsADeleteTheDatabaseAllows() {
        runDemo(plansThatReleaseMembersBeforeDelete());

        assertTrue(printed().contains("Deleted plan in use: true"), printed());
    }

    private void runDemo() {
        runDemo(plans);
    }

    private void runDemo(PlanRepository planRepository) {
        PrintStream out = new PrintStream(printed, true, StandardCharsets.UTF_8);
        new AkomaDemo(planRepository, members, out).run();
    }

    private PlanRepository plansThatReleaseMembersBeforeDelete() {
        return new PlanRepository() {
            @Override
            public Plan create(PlanDetails details) {
                return plans.create(details);
            }

            @Override
            public Optional<Plan> findById(int id) {
                return plans.findById(id);
            }

            @Override
            public List<Plan> findAll() {
                return plans.findAll();
            }

            @Override
            public boolean update(Plan plan) {
                return plans.update(plan);
            }

            @Override
            public boolean delete(int id) {
                members.findAll().forEach(member -> members.delete(member.id()));
                return plans.delete(id);
            }
        };
    }

    private String printed() {
        return printed.toString(StandardCharsets.UTF_8);
    }
}
