package com.amalitech.akoma.member;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.amalitech.akoma.TestDatabase;
import com.amalitech.akoma.persistence.DataAccessException;
import com.amalitech.akoma.plan.JdbcPlanRepository;
import com.amalitech.akoma.plan.PlanDetails;
import com.amalitech.akoma.plan.PlanRepository;
import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.stream.Stream;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Named;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.function.Executable;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;

class JdbcMemberRepositoryTest {

    private static final int UNKNOWN_ID = 999;

    private final PlanRepository plans = new JdbcPlanRepository(TestDatabase.dataSource());
    private final MemberRepository members = new JdbcMemberRepository(TestDatabase.dataSource());
    private int monthlyPlanId;

    @BeforeEach
    void startWithOnePlan() {
        TestDatabase.resetSchema();
        monthlyPlanId = plans.create(
                new PlanDetails("MONTHLY", new BigDecimal("200.00"), "per month")).id();
    }

    @Test
    void createStoresTheMemberWithAGeneratedId() {
        Member created = members.create(ama());

        assertEquals(Optional.of(created), members.findById(created.id()));
    }

    @Test
    void createReturnsTheStoredValues() {
        assertEquals(ama(), members.create(ama()).details());
    }

    @Test
    void createKeepsMissingNotesAsNull() {
        Member created = members.create(kofiWithoutNotes());

        assertNull(members.findById(created.id()).orElseThrow().details().notes());
    }

    @Test
    void printingAMemberHidesTheHealthNotes() {
        Member created = members.create(ama());

        assertFalse(created.toString().contains("Knee injury"), created.toString());
    }

    @Test
    void findByIdIsEmptyForAnUnknownId() {
        assertEquals(Optional.empty(), members.findById(UNKNOWN_ID));
    }

    @Test
    void findAllReturnsEveryMemberInIdOrder() {
        Member ama = members.create(ama());
        Member kofi = members.create(kofiWithoutNotes());

        assertEquals(List.of(ama, kofi), members.findAll());
    }

    @Test
    void updateReplacesTheMemberValues() {
        Member ama = members.create(ama());
        Member withNewPhone = new Member(ama.id(), new MemberDetails("Ama Mensah",
                "ama.m@example.com", "+233201112233", monthlyPlanId, "Knee injury"));

        assertTrue(members.update(withNewPhone));
        assertEquals(Optional.of(withNewPhone), members.findById(ama.id()));
    }

    @Test
    void updateReportsFalseForAnUnknownId() {
        assertFalse(members.update(new Member(UNKNOWN_ID, ama())));
    }

    @Test
    void deleteRemovesTheMember() {
        Member ama = members.create(ama());

        assertTrue(members.delete(ama.id()));
        assertEquals(Optional.empty(), members.findById(ama.id()));
    }

    @Test
    void deleteReportsFalseForAnUnknownId() {
        assertFalse(members.delete(UNKNOWN_ID));
    }

    @Test
    void createRefusesAnUpperCaseEmail() {
        MemberDetails upperCaseEmail = new MemberDetails(
                "Ama Mensah", "Ama.M@example.com", "0244123456", monthlyPlanId, null);

        assertThrows(DataAccessException.class, () -> members.create(upperCaseEmail));
    }

    @Test
    void createRefusesAnUnknownPlan() {
        MemberDetails unknownPlan = new MemberDetails(
                "Ama Mensah", "ama.m@example.com", "0244123456", UNKNOWN_ID, null);

        assertThrows(DataAccessException.class, () -> members.create(unknownPlan));
    }

    @Test
    void aPlanInUseByAMemberCannotBeDeleted() {
        members.create(ama());

        assertThrows(DataAccessException.class, () -> plans.delete(monthlyPlanId));
        assertTrue(plans.findById(monthlyPlanId).isPresent());
    }

    @ParameterizedTest
    @MethodSource("operationsOnAnUnreachableDatabase")
    void everyOperationReportsADatabaseFailure(Executable operation) {
        assertThrows(DataAccessException.class, operation);
    }

    static Stream<Named<Executable>> operationsOnAnUnreachableDatabase() {
        MemberRepository unreachable =
                new JdbcMemberRepository(TestDatabase.unreachableDataSource());
        MemberDetails details =
                new MemberDetails("Ama Mensah", "ama.m@example.com", "0244123456", 1, null);
        return Stream.of(
                Named.of("create", () -> unreachable.create(details)),
                Named.of("findById", () -> unreachable.findById(1)),
                Named.of("findAll", unreachable::findAll),
                Named.of("update", () -> unreachable.update(new Member(1, details))),
                Named.of("delete", () -> unreachable.delete(1)));
    }

    private MemberDetails ama() {
        return new MemberDetails(
                "Ama Mensah", "ama.m@example.com", "0244123456", monthlyPlanId, "Knee injury");
    }

    private MemberDetails kofiWithoutNotes() {
        return new MemberDetails(
                "Kofi Boateng", "kofi.b@example.com", "0209876543", monthlyPlanId, null);
    }
}
