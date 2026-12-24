CREATE TABLE roles (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255)
);

-- Re-create user_roles table for Many-to-Many relationship
DROP TABLE IF EXISTS user_roles;
CREATE TABLE user_roles (
    user_id UUID NOT NULL,
    role_id BIGINT NOT NULL,
    PRIMARY KEY (user_id, role_id),
    CONSTRAINT fk_user_roles_user FOREIGN KEY (user_id) REFERENCES user_accounts(user_id),
    CONSTRAINT fk_user_roles_role FOREIGN KEY (role_id) REFERENCES roles(id)
);

-- Seed initial roles
INSERT INTO roles (name, description) VALUES 
('USER', 'Standard user access'),
('ADMIN', 'System administrator'),
('SUPPORT_AGENT', 'Customer support representative'),
('BILLING_MANAGER', 'Manages billing and payments'),
('CONTENT_MODERATOR', 'Moderates user content');

-- Backfill default USER role for existing users
INSERT INTO user_roles (user_id, role_id)
SELECT u.user_id, r.id 
FROM user_accounts u, roles r 
WHERE r.name = 'USER';
