CREATE INDEX idx_articles_created_at ON articles (created_at DESC, id DESC);
CREATE INDEX idx_articles_author_created ON articles (author_id, created_at DESC, id DESC);
CREATE INDEX idx_authors_name ON authors (name);
