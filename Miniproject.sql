CREATE DATABASE IF NOT EXISTS social_network;
USE social_network;

CREATE TABLE users (
    user_id      INT PRIMARY KEY AUTO_INCREMENT,
    username     VARCHAR(50)  UNIQUE NOT NULL,
    password     VARCHAR(255) NOT NULL,
    email        VARCHAR(100) UNIQUE NOT NULL,
    created_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_active    BOOLEAN DEFAULT TRUE
);

CREATE TABLE posts (
    post_id      INT PRIMARY KEY AUTO_INCREMENT,
    user_id      INT NOT NULL,
    content      TEXT NOT NULL,
    created_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_deleted   BOOLEAN DEFAULT FALSE,
    
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE comments (
    comment_id   INT PRIMARY KEY AUTO_INCREMENT,
    post_id      INT NOT NULL,
    user_id      INT NOT NULL,
    content      TEXT NOT NULL,
    created_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE friends (
    user_id      INT NOT NULL,
    friend_id    INT NOT NULL,
    status       VARCHAR(20) NOT NULL DEFAULT 'pending',
    created_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    PRIMARY KEY (user_id, friend_id),
    FOREIGN KEY (user_id)   REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE,
    
    CHECK (user_id != friend_id),
    CHECK (status IN ('pending', 'accepted'))
);

CREATE TABLE likes (
    user_id      INT NOT NULL,
    post_id      INT NOT NULL,
    created_at   DATETIME DEFAULT CURRENT_TIMESTAMP,
    
    PRIMARY KEY (user_id, post_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE
);

CREATE INDEX idx_posts_created_at ON posts(created_at);
CREATE INDEX idx_posts_user_id     ON posts(user_id);
CREATE INDEX idx_comments_post_id  ON comments(post_id);
CREATE INDEX idx_likes_post_id     ON likes(post_id);
CREATE INDEX idx_friends_user_id   ON friends(user_id);

CREATE VIEW view_user_info AS
SELECT 
    user_id,
    username,
    email,
    created_at
FROM users 
WHERE is_active = TRUE;

CREATE VIEW view_post_statistics AS
SELECT 
    p.post_id,
    p.content,
    u.username AS author_name,
    COUNT(DISTINCT l.user_id)   AS total_likes,
    COUNT(DISTINCT c.comment_id) AS total_comments,
    p.created_at
FROM posts p
JOIN users u ON p.user_id = u.user_id
LEFT JOIN likes l ON p.post_id = l.post_id
LEFT JOIN comments c ON p.post_id = c.post_id
WHERE p.is_deleted = FALSE
GROUP BY p.post_id, p.content, u.username, p.created_at
ORDER BY p.created_at DESC;

DELIMITER //

CREATE PROCEDURE sp_add_user(
    IN p_username VARCHAR(50),
    IN p_password VARCHAR(255),
    IN p_email VARCHAR(100),
    OUT p_result VARCHAR(100)
)
BEGIN
    DECLARE email_count INT DEFAULT 0;
    
    START TRANSACTION;
    
    SELECT COUNT(*) INTO email_count FROM users WHERE email = p_email;
    
    IF email_count > 0 THEN
        SET p_result = 'Email đã được sử dụng';
        ROLLBACK;
    ELSE
        INSERT INTO users (username, password, email)
        VALUES (p_username, p_password, p_email);
        
        SET p_result = 'Đăng ký thành công';
        COMMIT;
    END IF;
END;

CREATE PROCEDURE sp_create_post(
    IN p_user_id INT,
    IN p_content TEXT,
    OUT p_new_post_id INT
)
BEGIN
    INSERT INTO posts (user_id, content)
    VALUES (p_user_id, p_content);
    
    SET p_new_post_id = LAST_INSERT_ID();
END;

CREATE PROCEDURE sp_get_friends(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT 
        u.user_id,
        u.username,
        u.email,
        f.created_at AS friend_since
    FROM friends f
    JOIN users u ON u.user_id = f.friend_id
    WHERE f.user_id = p_user_id 
      AND f.status = 'accepted'
      AND u.is_active = TRUE
    ORDER BY f.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;

DELIMITER ;

INSERT INTO users (username, password, email) VALUES
('alice',   '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'alice@gmail.com'),
('bob',     '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'bob@gmail.com'),
('charlie', '$2y$10$92IXUNpkjO0rOQ5byMi.Ye4oKoEa3Ro9llC/.og/at2.uheWG/igi', 'charlie@gmail.com');

INSERT INTO posts (user_id, content) VALUES
(1, 'Hôm nay thời tiết thật đẹp! Ai đi cà phê không?'),
(2, 'Mới học xong MySQL Stored Procedure, cảm giác pro vl 🔥'),
(3, 'Chia sẻ kinh nghiệm xây dựng Social Network mini project.');

INSERT INTO likes (user_id, post_id) VALUES
(2,1), (3,1), (1,2), (3,2), (1,3);

INSERT INTO comments (post_id, user_id, content) VALUES
(1, 2, 'Mình đi cùng!'),
(1, 3, 'Count me in!'),
(2, 1, 'Hay quá bro!'),
(3, 2, 'Cảm ơn bài viết hữu ích!');

INSERT INTO friends (user_id, friend_id, status) VALUES
(1,2,'accepted'),
(1,3,'accepted'),
(2,3,'accepted'),
(2,1,'accepted'),
(3,1,'accepted');

SELECT '✅ Database Social Network đã được tạo thành công!' AS message;