alter table required_feedback_awkward_moment drop constraint ck_required_feedback_awkward_moment;

alter table required_feedback_awkward_moment
    add constraint ck_required_feedback_awkward_moment
        check (awkward_moment in ('CUT', 'SLOW', 'CONTEXT', 'REPEAT', 'QUESTIONS', 'PERSONA', 'NAME', 'LONG', 'NONE'));
