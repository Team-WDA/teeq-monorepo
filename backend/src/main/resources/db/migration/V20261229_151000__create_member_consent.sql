-- 회원의 필수 동의 이력. 새 버전에 동의하면 행을 추가한다
create table member_consent (
    id uuid primary key,
    member_id uuid not null,
    consent_type varchar(50) not null,
    document_version varchar(50),
    agreed_at timestamptz not null,
    created_at timestamptz not null,
    updated_at timestamptz not null,
    deleted boolean not null default false,
    deleted_at timestamptz,
    constraint fk_member_consent_member foreign key (member_id) references member (id)
);

-- 문서가 없는 동의는 document_version이 null이므로 null도 같은 값으로 보고 중복을 막는다
create unique index uq_member_consent_active
    on member_consent (member_id, consent_type, document_version) nulls not distinct
    where deleted = false;
