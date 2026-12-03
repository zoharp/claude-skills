# `Not Set` — how Orcanos says "empty" in a combo

**Source: product owner, 2026-12-01.** Orcanos combos (list fields) have **no empty value**. The option **`Not Set`**
stands for *not selected*. It is also what the **mandatory rules** use to mean an empty value.

## Rules for code
1. **Read:** `Not Set` in a combo = nothing chosen. Treat it like `""`: show blank / "—", never count it as a category,
   group, score, name or completed field, and never send it to the AI as a fact.
2. **Mandatory:** a mandatory combo holding `Not Set` is **not filled in**. "Has text" is not a valid check. A mandatory
   rule that names `Not Set` is talking about the empty value.
3. **Write:** to clear a combo, choose that field's own `Not Set` option; don't assume `""` clears it. Take it from the
   field's `val` in `QW_Get_Item_Add_Edit` and send what the write call takes for that field (code or label). Which
   form each write call accepts for clearing is **not verified live**.
4. **Pickers:** keep the option selectable when the form offers it (it is how a person clears the field); on a mandatory
   field it must not pass validation.
5. **Filters / conditions:** "is empty" on a combo must also match `Not Set`.
6. **Combos only:** in a free-text field, `Not Set` is whatever the person typed.

## Spellings seen
| Value | Where |
|---|---|
| `Not Set` | `Obj_category`, work-item lists (code `"0"`, see `orcanos-supplier.md`) |
| `- Not Set -` | Priority |
| `Not set` | Severity of a new defect; Training List link field |
| `-- Not Set  --` (double space) | History old / new values |

Compare normalized: lower-case, collapse spaces, strip leading / trailing dashes and spaces → `not set` or `""`. A code
of `"0"` is empty only when that option's **label** is Not Set (`0` can be a real score or number).
Not the same thing: `Not Assigned` (no user) and Orcanos's `No Value` / `N/A` options, if a list has them.

```python
def is_not_set(label):
    return " ".join(str(label or "").lower().split()).strip("- ") in ("", "not set")
```

## See also
`orcanos-service-users.md` — `api.user` and other service accounts are dropped from user lists too (they are users, not people).
