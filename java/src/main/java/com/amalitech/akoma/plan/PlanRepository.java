package com.amalitech.akoma.plan;

import java.util.List;
import java.util.Optional;

public interface PlanRepository {

    Plan create(PlanDetails details);

    Optional<Plan> findById(int id);

    List<Plan> findAll();

    // Writes no plan_history row: that row needs the employee who made the change, and the CRUD
    // methods do not take one.
    boolean update(Plan plan);

    boolean delete(int id);
}
