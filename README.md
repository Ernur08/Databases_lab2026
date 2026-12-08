# Bonus Task: Baggage Check Update Trigger

A PostgreSQL trigger that automatically updates the `update_at` column of the
`baggage_check` table whenever a baggage check record (for example its
`check_result` status) is modified. The user does **not** need to write
`update_at` in the `UPDATE` statement.

All code is in [`baggage_check_trigger.sql`](baggage_check_trigger.sql).

## 1. Trigger function

```sql
CREATE OR REPLACE FUNCTION set_baggage_check_update_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.update_at := CURRENT_DATE;
    RETURN NEW;
END;
$$;
```

## 2. Trigger

```sql
CREATE TRIGGER trg_baggage_check_update_at
BEFORE UPDATE ON baggage_check
FOR EACH ROW
EXECUTE FUNCTION set_baggage_check_update_at();
```

## 3. Test queries

**One record:**

```sql
SELECT baggage_check_id, check_result, update_at
FROM baggage_check WHERE baggage_check_id = 1;

UPDATE baggage_check
SET check_result = 'checked'
WHERE baggage_check_id = 1;          -- update_at is not mentioned

SELECT baggage_check_id, check_result, update_at
FROM baggage_check WHERE baggage_check_id = 1;
```

**Multiple records in one statement:**

```sql
UPDATE baggage_check
SET check_result = 'rejected'
WHERE baggage_check_id IN (2, 3, 4);

SELECT baggage_check_id, check_result, update_at
FROM baggage_check
WHERE baggage_check_id IN (2, 3, 4)
ORDER BY baggage_check_id;
```

**Verification:**

```sql
SELECT COUNT(*) AS rows_updated_today
FROM baggage_check
WHERE update_at = CURRENT_DATE;
```

## 4. Test results

The script was run on PostgreSQL (test date: 2026-12-08).

Single update:

| baggage_check_id | check_result | update_at (before) | update_at (after) |
|---|---|---|---|
| 1 | pending → checked | 2024-01-10 | **2026-12-08** |

One `UPDATE` changing 3 rows:

| baggage_check_id | check_result | update_at (before) | update_at (after) |
|---|---|---|---|
| 2 | pending → rejected | 2024-01-11 | **2026-12-08** |
| 3 | checked → rejected | 2024-01-12 | **2026-12-08** |
| 4 | pending → rejected | 2024-01-13 | **2026-12-08** |

`rows_updated_today` = **4**, and `information_schema.triggers` shows
`trg_baggage_check_update_at | BEFORE | UPDATE | ROW`.

## 5. Explanation

- **Trigger function** `set_baggage_check_update_at()` returns type `TRIGGER`.
  Inside it, `NEW` is the new version of the row that is about to be saved.
  The function sets `NEW.update_at := CURRENT_DATE` and returns `NEW`, so the
  changed row is what PostgreSQL writes to the table.
- **BEFORE UPDATE** — the function runs *before* the row is written, so it can
  still change the values of `NEW`. (In an `AFTER` trigger changing `NEW` would
  have no effect.)
- **FOR EACH ROW** — the function runs once for every row affected by the
  `UPDATE`. That is why one `UPDATE ... WHERE baggage_check_id IN (2, 3, 4)`
  updated `update_at` in all 3 rows. A `FOR EACH STATEMENT` trigger would run
  only once and has no access to `NEW`.
- As a result, the user only changes `check_result`, and the database itself
  keeps `update_at` correct — it cannot be forgotten.

## How to run

```bash
psql -U postgres -d your_database -f baggage_check_trigger.sql
```

If your database already has a `baggage_check` table, the `CREATE TABLE IF NOT
EXISTS` step is skipped; remove the demo `INSERT` if you do not want sample rows
and change the IDs in the test queries to existing ones.
