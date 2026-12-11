package com.amalitech.akoma.plan;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.amalitech.akoma.TestDatabase;
import com.amalitech.akoma.persistence.DataAccessException;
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

class JdbcPlanRepositoryTest {

    private static final PlanDetails MONTHLY =
            new PlanDetails("MONTHLY", new BigDecimal("200.00"), "per month");
    private static final PlanDetails PAY_AS_YOU_GO =
            new PlanDetails("PAY_AS_YOU_GO", new BigDecimal("25.00"), "per class");
    private static final int UNKNOWN_ID = 999;

    private final PlanRepository plans = new JdbcPlanRepository(TestDatabase.dataSource());

    @BeforeEach
    void startWithEmptyTables() {
        TestDatabase.resetSchema();
    }

    @Test
    void createStoresThePlanWithAGeneratedId() {
        Plan created = plans.create(MONTHLY);

        assertEquals(Optional.of(created), plans.findById(created.id()));
    }

    @Test
    void createReturnsTheStoredValues() {
        assertEquals(MONTHLY, plans.create(MONTHLY).details());
    }

    @Test
    void findByIdIsEmptyForAnUnknownId() {
        assertEquals(Optional.empty(), plans.findById(UNKNOWN_ID));
    }

    @Test
    void findAllReturnsEveryPlanInIdOrder() {
        Plan monthly = plans.create(MONTHLY);
        Plan payAsYouGo = plans.create(PAY_AS_YOU_GO);

        assertEquals(List.of(monthly, payAsYouGo), plans.findAll());
    }

    @Test
    void updateReplacesThePlanValues() {
        Plan monthly = plans.create(MONTHLY);
        Plan repriced = new Plan(monthly.id(),
                new PlanDetails("MONTHLY", new BigDecimal("220.00"), "per month"));

        assertTrue(plans.update(repriced));
        assertEquals(Optional.of(repriced), plans.findById(monthly.id()));
    }

    @Test
    void updateReportsFalseForAnUnknownId() {
        assertFalse(plans.update(new Plan(UNKNOWN_ID, MONTHLY)));
    }

    @Test
    void deleteRemovesThePlan() {
        Plan monthly = plans.create(MONTHLY);

        assertTrue(plans.delete(monthly.id()));
        assertEquals(Optional.empty(), plans.findById(monthly.id()));
    }

    @Test
    void deleteReportsFalseForAnUnknownId() {
        assertFalse(plans.delete(UNKNOWN_ID));
    }

    @Test
    void createRefusesADuplicateName() {
        plans.create(MONTHLY);

        assertThrows(DataAccessException.class, () -> plans.create(MONTHLY));
    }

    @ParameterizedTest
    @MethodSource("operationsOnAnUnreachableDatabase")
    void everyOperationReportsADatabaseFailure(Executable operation) {
        assertThrows(DataAccessException.class, operation);
    }

    static Stream<Named<Executable>> operationsOnAnUnreachableDatabase() {
        PlanRepository unreachable = new JdbcPlanRepository(TestDatabase.unreachableDataSource());
        return Stream.of(
                Named.of("create", () -> unreachable.create(MONTHLY)),
                Named.of("findById", () -> unreachable.findById(1)),
                Named.of("findAll", unreachable::findAll),
                Named.of("update", () -> unreachable.update(new Plan(1, MONTHLY))),
                Named.of("delete", () -> unreachable.delete(1)));
    }
}
