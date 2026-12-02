// Package store is the PostgreSQL data-access layer. All queries are
// parameterised; the only dynamic SQL is the choice between constant fragments.
package store

import (
	"context"
	"fmt"
	"strings"

	"github.com/jackc/pgx/v5/pgxpool"

	"github.com/example/ffbio/internal/bio"
)

type Store struct{ pool *pgxpool.Pool }

func New(pool *pgxpool.Pool) *Store { return &Store{pool: pool} }

func (s *Store) Categories(ctx context.Context) ([]bio.Category, error) {
	rows, err := s.pool.Query(ctx, `
		SELECT c.id, c.slug, c.name, count(b.id)
		FROM categories c LEFT JOIN bios b ON b.category_id = c.id
		GROUP BY c.id ORDER BY c.id`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []bio.Category{}
	for rows.Next() {
		var c bio.Category
		if err := rows.Scan(&c.ID, &c.Slug, &c.Name, &c.Count); err != nil {
			return nil, err
		}
		out = append(out, c)
	}
	return out, rows.Err()
}

type ListFilter struct {
	Query      string // plain-text substring, case-insensitive
	CategoryID int16  // 0 = all
	Cursor     int64  // return rows with id > Cursor
	Limit      int
}

// List performs keyset pagination (no OFFSET), so page N costs the same as page 1.
func (s *Store) List(ctx context.Context, f ListFilter) (bio.Page, error) {
	args := []any{f.Cursor}
	conds := []string{"b.id > $1"}
	if f.CategoryID != 0 {
		args = append(args, f.CategoryID)
		conds = append(conds, fmt.Sprintf("b.category_id = $%d", len(args)))
	}
	if f.Query != "" {
		args = append(args, "%"+escapeLike(f.Query)+"%")
		conds = append(conds, fmt.Sprintf("b.plain ILIKE $%d", len(args)))
	}
	args = append(args, f.Limit+1) // one extra row tells us whether another page exists
	sql := fmt.Sprintf(`
		SELECT b.id, c.slug, b.code, b.plain, b.length
		FROM bios b JOIN categories c ON c.id = b.category_id
		WHERE %s ORDER BY b.id LIMIT $%d`, strings.Join(conds, " AND "), len(args))

	rows, err := s.pool.Query(ctx, sql, args...)
	if err != nil {
		return bio.Page{}, err
	}
	defer rows.Close()
	items := make([]bio.Bio, 0, f.Limit+1)
	for rows.Next() {
		var b bio.Bio
		var l int16
		if err := rows.Scan(&b.ID, &b.Category, &b.Code, &b.Plain, &l); err != nil {
			return bio.Page{}, err
		}
		b.Length = int(l)
		items = append(items, b)
	}
	if err := rows.Err(); err != nil {
		return bio.Page{}, err
	}
	page := bio.Page{Items: items}
	if len(items) > f.Limit {
		page.Items = items[:f.Limit]
		next := page.Items[f.Limit-1].ID
		page.NextCursor = &next
	}
	return page, nil
}

func escapeLike(s string) string {
	return strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(s)
}
