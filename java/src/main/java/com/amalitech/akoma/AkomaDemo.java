package com.amalitech.akoma;

import com.amalitech.akoma.member.Member;
import com.amalitech.akoma.member.MemberDetails;
import com.amalitech.akoma.member.MemberRepository;
import com.amalitech.akoma.persistence.DataAccessException;
import com.amalitech.akoma.plan.Plan;
import com.amalitech.akoma.plan.PlanDetails;
import com.amalitech.akoma.plan.PlanRepository;
import java.io.PrintStream;
import java.math.BigDecimal;

public final class AkomaDemo {

    private static final PlanDetails STUDENT_PLAN =
            new PlanDetails("STUDENT_MONTHLY", new BigDecimal("150.00"), "per month");
    private static final BigDecimal RAISED_PRICE = new BigDecimal("160.00");
    private static final String NEW_PHONE = "+233244000222";

    private final PlanRepository plans;
    private final MemberRepository members;
    private final PrintStream out;

    public AkomaDemo(PlanRepository plans, MemberRepository members, PrintStream out) {
        this.plans = plans;
        this.members = members;
        this.out = out;
    }

    public void run() {
        Plan plan = createAndRaisePlan();
        Member member = enrolAndUpdateMember(plan);
        tryDeletingPlanInUse(plan);
        // plan_name is unique, so a leftover plan would make the next run fail.
        deleteMemberThenPlan(member, plan);
    }

    private Plan createAndRaisePlan() {
        Plan created = plans.create(STUDENT_PLAN);
        out.println("Created   " + created);
        out.println("Found     " + plans.findById(created.id()).orElseThrow());
        out.println("All plans " + plans.findAll().stream().map(p -> p.details().name()).toList());
        Plan raised = new Plan(created.id(),
                new PlanDetails(STUDENT_PLAN.name(), RAISED_PRICE, STUDENT_PLAN.billing()));
        out.println("Updated   " + plans.update(raised) + " -> "
                + plans.findById(raised.id()).orElseThrow());
        return raised;
    }

    private Member enrolAndUpdateMember(Plan plan) {
        Member created = members.create(new MemberDetails(
                "Yaw Asante", "yaw.asante.demo@example.com", "0244000111", plan.id(), null));
        out.println("Created   " + created);
        out.println("Found     " + members.findById(created.id()).orElseThrow());
        MemberDetails before = created.details();
        Member updated = new Member(created.id(), new MemberDetails(before.name(),
                before.email(), NEW_PHONE, before.currentPlanId(), before.notes()));
        out.println("Updated   " + members.update(updated) + " -> "
                + members.findById(updated.id()).orElseThrow());
        return updated;
    }

    private void tryDeletingPlanInUse(Plan plan) {
        try {
            out.println("Deleted plan in use: " + plans.delete(plan.id()));
        } catch (DataAccessException refused) {
            // Expected: the member still uses the plan, so the foreign key refuses the delete.
            out.println("Refused   " + refused.getMessage() + ": "
                    + refused.getCause().getMessage());
        }
    }

    private void deleteMemberThenPlan(Member member, Plan plan) {
        out.println("Deleted   member " + member.id() + ": " + members.delete(member.id()));
        out.println("Deleted   plan " + plan.id() + ": " + plans.delete(plan.id()));
        out.println("Plan " + plan.id() + " still found: " + plans.findById(plan.id()).isPresent());
    }
}
