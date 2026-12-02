package bio

type Bio struct {
	ID       int64  `json:"id"`
	Category string `json:"category"`
	Code     string `json:"code"`
	Plain    string `json:"plain"`
	Length   int    `json:"length"`
}

type Category struct {
	ID    int16  `json:"id"`
	Slug  string `json:"slug"`
	Name  string `json:"name"`
	Count int64  `json:"count"`
}

// Page is one keyset-paginated slice. NextCursor is nil on the last page.
type Page struct {
	Items      []Bio  `json:"items"`
	NextCursor *int64 `json:"nextCursor"`
}
