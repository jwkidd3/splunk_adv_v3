# Lab 17 — Advanced eval and Statistics

**Module 18 · Advanced eval and Statistical Commands**

**App: `splunk_adv`.** Run every search and create every object in this app.

`stats` collapses events. `eventstats` and `streamstats` keep them and add
context: the total beside every row, the previous value beside this one. That
difference unlocks percentages, running totals, moving averages and gap
detection.

## Task 1 — Share of the whole with eventstats

**Scenario:** finance wants each product's share of total revenue.

1. Over **Last 30 days**:

   ```
   index=sales sourcetype=sales_entries
   | stats sum(total) as revenue by product_name
   | eventstats sum(revenue) as grand_total
   | eval share_pct=round(revenue/grand_total*100,1)
   | sort - revenue
   | table product_name, revenue, share_pct
   ```

2. Which product leads, and what share does it hold? ______________________

3. Add a second `eventstats` so each product is also compared with the
   category it belongs to.

   ```
   index=sales sourcetype=sales_entries
   | stats sum(total) as revenue by categoryId, product_name
   | eventstats sum(revenue) as category_total by categoryId
   | eval category_share=round(revenue/category_total*100,1)
   | sort categoryId, - revenue
   ```

4. Why is `stats sum(total) by product_name` alone unable to produce the share?
   ______________________

5. Run the step 1 search again and save it as **L17S1**.

## Task 2 — Running totals and moving averages with streamstats

6. Over **Last 30 days**:

   ```
   index=sales sourcetype=sales_entries
   | timechart span=1d sum(total) as revenue
   | streamstats sum(revenue) as running_total
   | streamstats window=7 avg(revenue) as avg_7d
   | eval avg_7d=round(avg_7d,0)
   ```

7. Add `| fields _time, revenue, avg_7d` (otherwise `running_total` flattens
   the other lines) and switch to the **Visualization** tab as a line chart. What does the moving average do to the daily noise?
   ______________________

8. Flag days that sit far from their own trend.

   ```
   index=sales sourcetype=sales_entries
   | timechart span=1d sum(total) as revenue
   | streamstats window=7 avg(revenue) as avg_7d stdev(revenue) as sd_7d
   | eval upper=avg_7d+2*sd_7d
   | where revenue>upper
   ```

   Which day stands out, and by roughly how much? ______________________

9. Run the step 6 search again and save it as **L17S2**.

## Task 3 — Per-group sequences

**Scenario:** security wants to know how long it takes a user's *second* failed
login to follow their first.

10. Over **Last 30 days**:

    ```
    index=security sourcetype=linux_secure vendor_action=Failed
    | sort 0 user _time
    | streamstats count as nth, earliest(_time) as first_failure by user
    | where nth=2
    | eval hours_between=round((_time-first_failure)/3600,1)
    | table user, hours_between
    ```

11. Why does `sort 0 user _time` come first? What would `streamstats` count if
    the events arrived newest-first? ______________________

12. Save as **L17S3**.

## Task 4 — Conditional logic and network tests

13. Over **Last 7 days**, bucket proxy traffic by size.

    ```
    index=network sourcetype=web_proxy
    | eval size_class=case(sc_bytes<2000000, "small",
                           sc_bytes<7000000, "medium",
                           true(), "large")
    | stats count, sum(sc_bytes) as bytes by size_class
    ```

14. Classify firewall sources as internal or external with `cidrmatch`.

    ```
    index=network sourcetype=firewall
    | eval scope=if(cidrmatch("10.0.0.0/8", src_ip), "internal", "external")
    | stats count by scope, action
    ```

15. What does `true()` do in the last branch of a `case`? What happens to an
    event that matches no branch and has no `true()`? ______________________

16. Save as **L17S4**.

## Task 5 — Multivalue fields

17. Over **Last 30 days**, list the products each channel sold and count them.

    ```
    index=sales sourcetype=sales_entries
    | stats values(product_name) as products, dc(product_name) as product_count by channel
    | eval products=mvjoin(products, ", ")
    ```

18. Expand one row per product instead.

    ```
    index=sales sourcetype=sales_entries
    | stats values(product_name) as products by channel
    | mvexpand products
    | stats count by products
    | sort - count
    ```

    Which channel sells the fewest products, and which products are sold by
    only two channels? ______________________

19. When would you prefer `values()` over `list()`? ______________________

20. Run the step 17 search again and save it as **L17S5**.

## Task 6 — Locating addresses

**Scenario:** where in the world are the people buying from the store, and where
is the blocked inbound firewall traffic coming from?

21. Over **Last 7 days**, resolve the purchasing addresses.

    ```
    index=web sourcetype=access_combined action=purchase status=200
    | iplocation clientip
    | stats count by Country
    | sort - count
    ```

    Then run just the first two lines and check the Fields sidebar on the
    **Events** tab for `City`, `Region`, `lat` and `lon`.

22. Plot them. Change the visualization to **Cluster Map** if it does not
    appear automatically.

    ```
    index=web sourcetype=access_combined action=purchase status=200
    | iplocation clientip
    | geostats count by Country
    ```

23. Some addresses get no location. Check how many here.

    ```
    index=web sourcetype=access_combined action=purchase status=200
    | iplocation clientip
    | stats count(eval(isnull(Country))) as unlocated, count as total
    ```

    ________ of ________. What kind of address does `iplocation` fail on, and
    what would you do about it before mapping? ______________________

24. Combine it with Task 4. Locate only the **external** firewall sources and see
    which countries blocked traffic came from.

    ```
    index=network sourcetype=firewall action=blocked
    | eval scope=if(cidrmatch("10.0.0.0/8", src_ip), "internal", "external")
    | where scope="external"
    | iplocation src_ip
    | stats count by Country
    | sort - count
    ```

    Why filter before `iplocation` rather than after? ______________________

25. Save step 22 as **L17S6**.

## The saved searches

<details>
<summary>Expand after attempting.</summary>

**L17S1** — **Last 30 days**

```
index=sales sourcetype=sales_entries
| stats sum(total) as revenue by product_name
| eventstats sum(revenue) as grand_total
| eval share_pct=round(revenue/grand_total*100,1)
| sort - revenue
| table product_name, revenue, share_pct
```

**L17S2** — **Last 30 days**

```
index=sales sourcetype=sales_entries
| timechart span=1d sum(total) as revenue
| streamstats sum(revenue) as running_total
| streamstats window=7 avg(revenue) as avg_7d
| eval avg_7d=round(avg_7d,0)
```

**L17S3** — **Last 30 days**

```
index=security sourcetype=linux_secure vendor_action=Failed
| sort 0 user _time
| streamstats count as nth, earliest(_time) as first_failure by user
| where nth=2
| eval hours_between=round((_time-first_failure)/3600,1)
| table user, hours_between
```

**L17S4** — **Last 7 days**

```
index=network sourcetype=firewall
| eval scope=if(cidrmatch("10.0.0.0/8", src_ip), "internal", "external")
| stats count by scope, action
```

**L17S5** — **Last 30 days**

```
index=sales sourcetype=sales_entries
| stats values(product_name) as products, dc(product_name) as product_count by channel
| eval products=mvjoin(products, ", ")
```

**L17S6** — **Last 7 days**

```
index=web sourcetype=access_combined action=purchase status=200
| iplocation clientip
| geostats count by Country
```

</details>

## Answers

<details>
<summary>Expand after attempting.</summary>

**Step 4** — `stats` returns one row per product and discards the rest, so no row
can see the total. `eventstats` computes the total across all rows and writes it
onto every one, which is what the division needs.

**Step 7** — It smooths the day-to-day variation and shows direction. The moving
average lags the data by about half its window.

**Step 8** — One day is far above the rest, at about three times its 7-day average:
a promotion a few days before the data was generated. Natural variation may flag a
smaller day as well.

**Step 11** — `streamstats` works through events in the order it receives them.
Search results arrive newest-first, so without the sort the "second" failure
would really be the second most recent, and `first_failure` would hold the wrong
timestamp.

**Step 15** — `true()` always matches, so it acts as the default branch. An event
matching no branch gets a null value, which then disappears from `stats ... by`
unless you handle it.

**Step 18** — `phone` sells the fewest: it has no footwear or apparel. `online`
sells all 14, `retail` has no navigation and `partner` no tents or navigation. The
two navigation products, the Meridian GPS and the Lodestone Compass, are sold by
only two channels (`online` and `phone`).

**Step 19** — `values()` returns each distinct value once, sorted. `list()` keeps
duplicates and original order, and is capped at 100 values. Use `values()` for
"which" and `list()` for "in what order".

**Step 23** — Expect none or very few: the purchasing addresses are public.
Private and reserved addresses (such as 10.x.x.x) have no location,
and so do public addresses missing from the bundled database. Filter them out, or
`fillnull value="Unknown" Country`, before mapping so they do not form an
unlabelled bucket.

**Step 24** — Internal 10.x.x.x addresses have no location. Filtering first means
`iplocation` only works on events it can resolve, and no unlabelled bucket reaches
the chart.

</details>
