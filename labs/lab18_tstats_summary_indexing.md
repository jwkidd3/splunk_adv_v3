# Lab 18 — tstats, Accelerated Data Models and Summary Indexing

**Module 19 · Accelerating Searches**

**App: `splunk_adv`.** Run every search and create every object in this app.

A search that scans five thousand events does not need help. The same search
over fifty million does. This lab makes the same question cheaper three ways:
read only indexed fields, read a pre-built summary of a data model, and read a
summary you wrote yourself.

## Task 1 — tstats on indexed fields

1. Over **Last 30 days**, run the ordinary version and open
   **Job → Inspect Job**.

   ```
   index=web sourcetype=access_combined
   | stats count by host
   ```

   Note `scanCount` and the run duration. ________ / ________

2. Now the same question with `tstats`.

   ```
   | tstats count where index=web sourcetype=access_combined by host
   ```

   Inspect that job as well. Note `scanCount` and the run duration.
   ________ / ________

3. `tstats` reads the index's own lookup tables, so it can only see
   **indexed** fields: `host`, `source`, `sourcetype`, `index`, `_time`. Try a
   search-time field.

   ```
   | tstats count where index=web sourcetype=access_combined by status
   ```

   What do you get, and why? ______________________

4. Counts per day per host work, because `_time` is indexed.

   ```
   | tstats count where index=web sourcetype=access_combined by _time span=1d, host
   ```

5. Save the step 4 search as **L18S1**.

## Task 2 — tstats on a data model

6. A data model brings search-time fields within reach. Over
   **Last 30 days**:

   ```
   | tstats count from datamodel=Harborview_Web by Web.action
   ```

7. Add a filter and a second split.

   ```
   | tstats count from datamodel=Harborview_Web where Web.status>=500 by host, Web.categoryId
   ```

8. This ran against the raw data, because the model is not accelerated yet.
   Find out how it performed: open **Job → Inspect Job** and note the duration.
   ________

9. Save as **L18S2**.

## Task 3 — Accelerate the model

10. Go to **Settings → Data models**, find **Harborview Web**, and choose
    **Edit → Edit Acceleration**.

11. Tick **Accelerate**, set **Summary Range** to **7 Days**, and save.

12. Open the model's row (the **>** at the left) and watch the
    **Acceleration** status, reloading the page and reopening the row to refresh
    it, until it reports 100% complete. This can take about ten minutes. Until it does, the next search returns partial results.

13. Run both forms, over **Last 7 days**.

    ```
    | tstats summariesonly=true count from datamodel=Harborview_Web by Web.action
    ```

    ```
    | tstats summariesonly=false count from datamodel=Harborview_Web by Web.action
    ```

    Do the counts match, or nearly? ________ If the first is lower, why?
    ______________________

14. Compare durations with step 8. ________

15. Save the first search as **L18S3**.

## Task 4 — Write your own summary

**Scenario:** a daily revenue-by-channel report is run by half the company. Each
run reads every sales event. Compute it once and store the result.

16. Over **Last 30 days**, build the daily result.

    ```
    index=sales sourcetype=sales_entries
    | bin _time span=1d
    | stats sum(total) as revenue, count as orders by _time, channel
    ```

    How many rows? ________ (days × channels)

17. Write it into the built-in `summary` index.

    ```
    index=sales sourcetype=sales_entries
    | bin _time span=1d
    | stats sum(total) as revenue, count as orders by _time, channel
    | collect index=summary source=hv_daily_revenue
    ```

18. Read it back. This search touches the summary rows, not the sales events.

    ```
    index=summary source=hv_daily_revenue
    | timechart span=1d sum(revenue) by channel
    ```

19. Compare `scanCount` for step 16 with step 18. ________ / ________

20. Run step 17 a second time, then step 18 again. What happened to revenue,
    and why? ______________________

21. Remove the duplicate rows.

    ```
    index=summary source=hv_daily_revenue
    | delete
    ```

    `delete` needs the `can_delete` role, which even `admin` does not have by
    default. If it reports insufficient privileges, go to **Settings → Users**,
    click your user name, and under **Assign roles** tick `can_delete` and move
    it to **Selected item(s)** with the **>** arrow. Tick the acknowledgement box
    beside **Save**, click **Save**, then run the search again. On a shared
    server, ask your instructor. This is also why a production summary search writes only the
    **previous** period, on a schedule, once.

22. Save step 17 as a report named **L18S4**. Open the **Reports** page and, on
    the **L18S4** row, choose **Edit → Edit schedule**. Tick **Schedule report**,
    set **Schedule Run** to **Every day** and **Time range** to **Yesterday**, so
    each run adds one day, then save. (Opening the report itself only brings up a
    security warning about `collect`.)

## The saved searches

<details>
<summary>Expand after attempting.</summary>

**L18S1** — **Last 30 days**

```
| tstats count where index=web sourcetype=access_combined by _time span=1d, host
```

**L18S2** — **Last 30 days**

```
| tstats count from datamodel=Harborview_Web where Web.status>=500 by host, Web.categoryId
```

**L18S3** — **Last 7 days**

```
| tstats summariesonly=true count from datamodel=Harborview_Web by Web.action
```

**L18S4** — **Last 30 days** for the first run, **Yesterday** once scheduled

```
index=sales sourcetype=sales_entries
| bin _time span=1d
| stats sum(total) as revenue, count as orders by _time, channel
| collect index=summary source=hv_daily_revenue
```

</details>

## Answers

<details>
<summary>Expand after attempting.</summary>

**Step 2** — The duration is usually shorter. `scanCount` may look the same,
but `tstats` reads no raw events; it answers from the index's tsidx files.

**Step 3** — Nothing useful: `status` is extracted at search time, so it is not in
the tsidx files. `tstats` cannot see it. This is the main limit of `tstats` on raw
indexes, and the reason data models can be accelerated.

**Step 13** — They should match, or differ by a handful of events at the edge of the summary range, once the build is complete. With
`summariesonly=true` Splunk reads only what has been summarised, so a model still
building, or a time range wider than the summary range, returns fewer events.
`summariesonly=false` falls back to the raw data for the rest, which is complete
but slower.

**Step 16** — Roughly 30 days × 4 channels, so about 120 rows.

**Step 19** — The summary search scans around a hundred rows, against several thousand
sales events. On a real index that ratio is the whole point.

**Step 20** — Revenue doubles. `collect` appends, it does not replace, and every
run writes the whole result again. A summary search must write each period exactly
once.

</details>
