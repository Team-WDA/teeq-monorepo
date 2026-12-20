-- 성격과 말투를 말투/태도로 분리한다. 과거 행은 persona_fit_*을 유지하고 새 행은 tone/attitude만 채운다
alter table detailed_feedback alter column persona_fit_score drop not null;

alter table detailed_feedback add column tone_fit_score integer;
alter table detailed_feedback add column tone_fit_reason varchar(100);
alter table detailed_feedback add column attitude_fit_score integer;
alter table detailed_feedback add column attitude_fit_reason varchar(100);

alter table detailed_feedback add constraint ck_detailed_feedback_tone_fit_score
    check (tone_fit_score between 1 and 5);
alter table detailed_feedback add constraint ck_detailed_feedback_attitude_fit_score
    check (attitude_fit_score between 1 and 5);
alter table detailed_feedback add constraint ck_detailed_feedback_persona_or_tone_attitude
    check (persona_fit_score is not null or (tone_fit_score is not null and attitude_fit_score is not null));
