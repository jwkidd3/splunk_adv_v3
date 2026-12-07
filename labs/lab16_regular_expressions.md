# Lab 16 — Regular Expressions with rex

**Module 17 · Regular Expressions and Field Extraction in SPL**

**App: `splunk_adv`.** Run every search and create every object in this app.

Some data never gets a field extraction: the raw text carries the answer and
nobody has written the pattern. `rex` lets you write it inline, test it
immediately, and decide afterwards whether it deserves to become a knowledge
object.

## Task 1 — Extract a field from the raw event

**Scenario:** the product team wants to know which devices browse the store.
The device is buried in the user-agent string.

1. Over **Last 7 days**, look at one raw event.

   ```
   index=web sourcetype=access_combined
   | head 1
   | table _raw
   ```

   Find the part of the line inside the first pair of parentheses.

2. Capture it with a named group.

   ```
   index=web sourcetype=access_combined
   | rex "\((?<device>[^;)]+)[;)]"
   | stats count by device
   | sort - count
   ```

   How many distinct devices? ________

3. Read the regex aloud: a literal `(`, then one or more characters that are
   not `;` or `)`, captured as `device`, then a `;` or `)`. Why is the literal
   parenthesis escaped? ______________________

4. Save as **L16S1**.

## Task 2 — Extract a number and use it

5. The last value on each store line is a response time in milliseconds.
   Extract it.

   ```
   index=web sourcetype=access_combined
   | rex "\((?<device>[^;)]+)[;)]"
   | rex "\"\s(?<resp_ms>\d+)\s*$"
   | stats count, avg(resp_ms) as avg_ms, perc95(resp_ms) as p95_ms by device
   | eval avg_ms=round(avg_ms,0)
   | sort - p95_ms
   ```

6. Which device has the slowest 95th percentile? ______________________

7. Remove `\s*$` from the regex and run it again. What changes, and why does
   anchoring to the end of the line matter here? ______________________

8. Put `\s*$` back, then save as **L16S2**.

## Task 3 — Parse a format Splunk does not understand

**Scenario:** the mobile beta writes comma-separated lines with a `key:value`
tail. Splunk extracts nothing useful from it.

9. Over **Last 30 days**, look at the raw data.

   ```
   index=apps sourcetype=trailmate_beta
   | head 3
   | table _raw
   ```

10. Pull out all six pieces in one `rex`.

    ```
    index=apps sourcetype=trailmate_beta
    | rex "^[^,]+,(?<client_ip>[^,]+),(?<app_version>[^,]+),(?<app_event>[^,]+),user:(?<email>\S+)\s+DeviceName:(?<device_name>\S+)\s+action:(?<result>\S+)\s+role:(?<role>\w+)"
    | stats count by app_version, result
    ```

11. Which app version has the highest proportion of `failed`?

    ```
    index=apps sourcetype=trailmate_beta
    | rex "^[^,]+,[^,]+,(?<app_version>[^,]+),[^,]+,user:\S+\s+DeviceName:\S+\s+action:(?<result>\S+)"
    | stats count as total, count(eval(result="failed")) as failed by app_version
    | eval failed_pct=round(failed/total*100,1)
    | sort - failed_pct
    ```

    Version: ________

12. Save as **L16S3**.

## Task 4 — Several matches in one event, and two-step extraction

13. `max_match=0` returns every match instead of the first.

    ```
    index=apps sourcetype=trailmate_beta
    | head 5
    | rex max_match=0 "(?<keys>[A-Za-z]+):\S+"
    | eval key_count=mvcount(keys)
    | table keys, key_count
    ```

    How many keys per event? ________

14. Extracting in two steps is often clearer than one hard pattern. Split the
    proxy URL into host parts.

    ```
    index=network sourcetype=web_proxy
    | rex field=cs_url "https?://(?<domain>[^/]+)/"
    | rex field=domain "^(?<subdomain>[^.]+)\.(?<base_domain>.+)$"
    | stats count by subdomain
    | sort - count
    | head 10
    ```

15. Save as **L16S4**.

## Task 5 — Masking data with sed mode, and regex as a filter

**Scenario:** you need to paste authentication events into a ticket without
exposing usernames or full source addresses.

16. Over **Last 7 days**:

    ```
    index=security sourcetype=linux_secure "Failed password"
    | rex mode=sed field=_raw "s/for (invalid user )?[A-Za-z0-9._-]+ from/for USER from/"
    | rex mode=sed field=_raw "s/from (\d+\.\d+)\.\d+\.\d+/from \1.x.x/"
    | head 5
    | table _raw
    ```

17. `regex` keeps or drops events by pattern, with no extraction. Count the
    server errors both ways.

    ```
    index=web sourcetype=access_combined
    | regex _raw="\"\s5\d\d\s"
    | stats count
    ```

    ```
    index=web sourcetype=access_combined status>=500
    | stats count
    ```

    Do the counts agree? ________ Which of the two would you rather maintain,
    and why? ______________________

18. Run the step 16 search again and save it as **L16S5**.

## The saved searches

<details>
<summary>Expand after attempting.</summary>

**L16S1** — **Last 7 days**

```
index=web sourcetype=access_combined
| rex "\((?<device>[^;)]+)[;)]"
| stats count by device
| sort - count
```

**L16S2** — **Last 7 days**

```
index=web sourcetype=access_combined
| rex "\((?<device>[^;)]+)[;)]"
| rex "\"\s(?<resp_ms>\d+)\s*$"
| stats count, avg(resp_ms) as avg_ms, perc95(resp_ms) as p95_ms by device
| eval avg_ms=round(avg_ms,0)
| sort - p95_ms
```

**L16S3** — **Last 30 days**

```
index=apps sourcetype=trailmate_beta
| rex "^[^,]+,[^,]+,(?<app_version>[^,]+),[^,]+,user:\S+\s+DeviceName:\S+\s+action:(?<result>\S+)"
| stats count as total, count(eval(result="failed")) as failed by app_version
| eval failed_pct=round(failed/total*100,1)
| sort - failed_pct
```

**L16S4** — **Last 30 days**

```
index=network sourcetype=web_proxy
| rex field=cs_url "https?://(?<domain>[^/]+)/"
| rex field=domain "^(?<subdomain>[^.]+)\.(?<base_domain>.+)$"
| stats count by subdomain
| sort - count
| head 10
```

**L16S5** — **Last 7 days**

```
index=security sourcetype=linux_secure "Failed password"
| rex mode=sed field=_raw "s/for (invalid user )?[A-Za-z0-9._-]+ from/for USER from/"
| rex mode=sed field=_raw "s/from (\d+\.\d+)\.\d+\.\d+/from \1.x.x/"
| head 5
| table _raw
```

</details>

## Answers

<details>
<summary>Expand after attempting.</summary>

**Step 2** — Several, such as iPhone, Windows, Macintosh and X11. Counts vary
with the data, so compare with your neighbour rather than a fixed number.

**Step 3** — Parentheses mean grouping in a regular expression. Escaped, `\(`
matches the literal character in the user-agent string. The unescaped `(?<device>…)`
is the capture group.

**Step 7** — Dropping the end anchor lets `\d+` match the first number that
follows any quotation mark and space, which is the HTTP status code rather than
the response time, so the averages drop to about 200. Anchoring to the end of the line removes the ambiguity.

**Step 13** — Four: `user`, `DeviceName`, `action` and `role`. The leading
timestamp contains colons, but digits precede them, so `[A-Za-z]+:` skips it.

**Step 17** — The counts should agree. Both read the same events; the difference
is that `status` is a named, documented field and the pattern is a guess about the
raw text that breaks the day the format changes. Reach for `regex` only when no
field exists.

</details>
