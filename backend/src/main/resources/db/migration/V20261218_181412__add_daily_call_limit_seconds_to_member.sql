alter table member add column daily_call_limit_seconds integer;
update member set daily_call_limit_seconds = 1800;
alter table member add constraint ck_member_daily_call_limit_seconds
    check (daily_call_limit_seconds is null or daily_call_limit_seconds > 0);
