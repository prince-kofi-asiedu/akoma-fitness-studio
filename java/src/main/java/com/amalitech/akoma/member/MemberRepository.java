package com.amalitech.akoma.member;

import java.util.List;
import java.util.Optional;

public interface MemberRepository {

    Member create(MemberDetails details);

    Optional<Member> findById(int id);

    List<Member> findAll();

    // Writes no member_plan_changes row: that row needs the employee who made the change, and
    // the CRUD methods do not take one.
    boolean update(Member member);

    boolean delete(int id);
}
