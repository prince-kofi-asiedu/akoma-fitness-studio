package com.amalitech.akoma.member;

public record MemberDetails(
        String name, String email, String phone, int currentPlanId, String notes) {

    // Notes hold health information, which the default toString would print in logs and
    // assertion failures.
    @Override
    public String toString() {
        return "MemberDetails[name=" + name + ", email=" + email + ", phone=" + phone
                + ", currentPlanId=" + currentPlanId + ", notes=***]";
    }
}
