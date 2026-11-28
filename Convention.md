# Naming Convention

Types of names style used are `snake_case`, `camelCase`, `PascalCase` and `MACRO_CASE`.

- **Variable:** `snake_case`
- **Const Value:** `MACRO_CASE`
- **Function:** `camelCase`
- **Type Function:** `PascalCase`
- **Struct:** `PascalCase`
- **Enum:** `PascalCase`
- **Union:** `PascalCase`
- **Type Linked Function** `Type_camelCase`

---

# Log Levels

Following code tags are used in code.


| **Log Level** | **Purpose** |
| -- | -- |
| `FATAL` |	When Your System Cannot Recover |
| `ERROR` | Something Broke but the System Is Still Running |
| `WARN` | When Something Looks Off but Is Still Working |
| `INFO` | Operational Milestones and Routine Events |
| `DEBUG` | Diagnostic Logs for Troubleshooting |
| `TRACE` | Deep Dive into Execution Path |


[Xurrent](https://www.xurrent.com/blog/log-levels)

---

# Code Tags

Following code tags are used in code.


| **Mnemonic** | **Purpose** | **When to Use** |
| -- | --| -- |
| `TODO` |	Planned change | For a feature or expansion that is intentionally delayed. |
| `FIXME` | Broken code | Code that is known to fail or misbehave and needs an urgent fix. |
| `BUG`	| Confirmed issue |Marks an edge case or defect that has been officially logged in an issue tracker. |
| `HACK` | Code smell | Works, but it’s a quick-and-dirty workaround. It needs a future refactor. |
| `NOTE` | Inner documentation | Explains a non-obvious choice, critical architectural decision, or pitfall. |
| `TODOC` | Missing docs | Specifically signals that a class, API endpoint, or method needs documentation. |
| `RFE` | Feature Request | Marks an optimization pathway or an architectural Request For Enhancement. |

