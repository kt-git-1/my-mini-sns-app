create table users (
    id bigserial primary key,
    username varchar(30) not null unique,
    password varchar(255) not null,
    created_at timestamptz not null default now()
);

create table posts (
    id bigserial primary key,
    user_id bigint not null references users(id),
    content varchar(280) not null,
    created_at timestamptz not null default now()
);
