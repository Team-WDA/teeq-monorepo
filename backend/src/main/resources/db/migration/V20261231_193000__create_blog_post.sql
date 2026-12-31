-- 소개 사이트(Behind TeeQ)의 블로그 글. 임시저장 글은 아직 비어 있는 항목이 있을 수 있어 slug, category 등은 null을 허용한다
create table blog_post (
    id uuid primary key,
    slug varchar(100),
    title varchar(200) not null,
    summary varchar(500) not null,
    category varchar(30),
    cover_image_key varchar(100),
    cover_background_color varchar(7) not null,
    author_name varchar(50) not null,
    published_date date,
    body text not null,
    status varchar(20) not null,
    created_at timestamptz not null,
    updated_at timestamptz not null,
    deleted boolean not null default false,
    deleted_at timestamptz
);

create unique index uq_blog_post_slug_active on blog_post (slug) where deleted = false;
create index idx_blog_post_status_published_date on blog_post (status, published_date desc);
