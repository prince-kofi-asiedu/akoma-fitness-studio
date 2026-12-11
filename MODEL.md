# Akoma Fitness Studio: Data Model

## Conceptual ERD

The business entities of the studio and how they relate, with cardinality but no attributes.

```mermaid
erDiagram
    MEMBER ||--o{ CLASS_BOOKING : "makes"
    CLASS_SESSION ||--o{ CLASS_BOOKING : "receives"
    TRAINER ||--o{ CLASS_SESSION : "teaches"
    CLASS_TYPE ||--o{ CLASS_SESSION : "is scheduled as"
    PLAN ||--o{ MEMBER : "is held by"
    PLAN ||--o{ CLASS_BOOKING : "applies to"
    MEMBER ||--o{ MEMBER_PLAN_CHANGE : "undergoes"
    PLAN ||--o{ MEMBER_PLAN_CHANGE : "changed from"
    PLAN ||--o{ MEMBER_PLAN_CHANGE : "changed to"
    EMPLOYEE ||--o{ MEMBER_PLAN_CHANGE : "records"
    PLAN ||--o{ PLAN_HISTORY : "is tracked in"
    EMPLOYEE |o--o{ PLAN_HISTORY : "records"
    ROLE ||--o{ EMPLOYEE : "is assigned to"
    EMPLOYEE ||--o{ EMPLOYEE_HISTORY : "has"
    ROLE ||--o{ EMPLOYEE_HISTORY : "appears in"
    EMPLOYEE |o--o{ EMPLOYEE_HISTORY : "records"
```

## Logical ERD

The normalized tables with their columns, PostgreSQL types, primary and foreign keys, and relationships.

```mermaid
erDiagram
    member {
        integer member_id PK
        text member_name
        text member_email
        text member_phone
        integer current_plan FK
        text member_notes
        uuid pseudonym
    }

    class_booking {
        integer booking_id PK
        integer member_id FK
        integer class_session_id FK
        timestamptz booked_at
        integer plan_id FK
    }

    class_session {
        integer class_session_id PK
        integer class_type_id FK
        timestamptz class_datetime
        smallint class_capacity
        integer trainer_id FK
    }

    trainer {
        integer trainer_id PK
        text trainer_name
    }

    plan {
        integer plan_id PK
        text plan_name
        numeric price_ghs
        text billing
    }

    class_type {
        integer class_type_id PK
        text class_name
    }

    member_plan_changes {
        integer plan_change_id PK
        integer member_id FK
        integer old_plan FK
        integer new_plan FK
        date changed_on
        integer changed_by FK
    }

    plan_history {
        integer plan_history_id PK
        integer plan_id FK
        text plan_name
        numeric price_ghs
        text billing
        date changed_on
        integer changed_by FK
    }

    employee {
        integer employee_id PK
        integer role_id FK
        text employee_name
    }

    role {
        integer role_id PK
        text title
    }

    employee_history {
        integer employee_history_id PK
        integer role_id FK
        integer employee_id FK
        integer changed_by FK
        date changed_on
    }

    member ||--o{ class_booking : "makes"
    class_session ||--o{ class_booking : "receives"
    trainer ||--o{ class_session : "teaches"
    class_type ||--o{ class_session : "is scheduled as"
    plan ||--o{ member : "is held by"
    plan ||--o{ class_booking : "applies to"
    member ||--o{ member_plan_changes : "undergoes"
    plan ||--o{ member_plan_changes : "changed from"
    plan ||--o{ member_plan_changes : "changed to"
    employee ||--o{ member_plan_changes : "records"
    plan ||--o{ plan_history : "is tracked in"
    employee |o--o{ plan_history : "records"
    role ||--o{ employee : "is assigned to"
    employee ||--o{ employee_history : "has"
    role ||--o{ employee_history : "appears in"
    employee |o--o{ employee_history : "records"
```

`member.pseudonym` is added by `sql/schema/03_pseudonymised_analytics.sql`. It is a random code,
unique per member, that the database fills in for every member. The `akoma_analytics` views
(`member`, `session`, `booking`) show the same facts as the tables above, with each member shown
only as this code and no names, contact details or notes.