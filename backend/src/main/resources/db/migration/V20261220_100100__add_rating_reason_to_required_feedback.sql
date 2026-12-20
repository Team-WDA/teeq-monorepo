alter table required_feedback add column rating_reason varchar(100);

alter table required_feedback
    add constraint ck_required_feedback_rating_reason
        check (rating_reason is null or rating <= 3);
