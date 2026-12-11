package com.amalitech.akoma.member;

public record MemberDetails(
        String name, String email, String phone, int currentPlanId, String notes) {
}
