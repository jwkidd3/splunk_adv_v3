# Lab 6 — Correlating Events

**Module 6 · Correlating Events**

**App: `splunk_adv`.** Run every search and create every object in this app.

## Task 1 — Group store traffic into sessions

1. Over **Last 24 hours**, list store events with the fields that matter.

   ```
   index=web sourcetype=access_combined
   | table _time, clientip, JSESSIONID, action
   ```

2. Keep only events that carry an action.

   ```
   index=web sourcetype=access_combined action=*
   ```

3. Remove the `table` command and group the events into sessions.

   ```
   | transaction JSESSIONID
   ```

4. Display the result as a table of `JSESSIONID`, `clientip` and `action`.

5. The `action` column lists each value once, alphabetically, rather than in
   the order they happened. Why? ______________________

6. Keep only sessions that contain a purchase.

   ```
   | search action=purchase
   ```

   > The `search` must come *after* `transaction`. Put it before and you
   > remove the view and cart events that make up the rest of the session.

7. Save as **L6S1**.

## Task 2 — Session length and event count

8. Re-run L6S1 in **Verbose** mode and open the **Events** tab. Note the two
   fields `transaction` added: `duration` and `eventcount`.

9. Back in **Smart** mode, add them to your table after `clientip`.

10. Convert duration to minutes, to one decimal place.

    ```
    | eval durationMinutes = round(duration/60, 1)
    ```

11. Keep only sessions longer than a minute, and display `JSESSIONID`,
    `clientip`, `action`, `durationMinutes` and `eventcount` in that order.

12. Save as **L6S2**.

## Task 3 — Cart to checkout

13. Over **Last 24 hours**, group store events by `clientip` this time, and
    keep only the journeys that begin with a cart addition and end with a
    purchase.

    ```
    index=web sourcetype=access_combined
    | transaction clientip
        startswith=(action="addtocart")
        endswith=(action="purchase")
        maxspan=30m maxpause=10m
    ```

14. Table `clientip`, `JSESSIONID`, `product_name`, `action`, `duration` and
    `eventcount`.

15. Remove `maxspan` and `maxpause` and re-run. Does the longest `duration`
    change? What could go wrong without them? ______________________

16. Save the constrained version as **L6S3**.

## Task 4 — The same answer with stats

17. Answer Task 1's question again without `transaction`.

    ```
    index=web sourcetype=access_combined action=*
    | stats range(_time) as duration,
            count as eventcount,
            values(action) as actions,
            dc(clientip) as ips
            by JSESSIONID
    | where isnotnull(mvfind(actions, "purchase"))
    ```

18. Compare the two in the Job Inspector. Record both numbers.

    | Search | Elapsed | scanCount |
    | ------ | ------- | --------- |
    | L6S1 (`transaction`) | | |
    | Step 17 (`stats`) | | |

19. Which is faster, and by roughly what factor? Is the gap as large as you
    expected? ______________________

20. Name one thing `transaction` gave you here that `stats` did not.
    ______________________

## The saved searches

Each report as it stands at the moment you save it, assembled from the steps
that build it. Useful for checking a student's screen, or for picking the lab
up in the middle.

<details>
<summary>Expand after attempting.</summary>

**L6S1** — step 7, **Last 24 hours**

```
index=web sourcetype=access_combined action=*
| transaction JSESSIONID
| table JSESSIONID, clientip, action
| search action=purchase
```

> The `search` comes after `transaction`, as step 6 warns. Before it, you
> would filter away the view and cart events the session is made of.

**L6S2** — step 12, **Last 24 hours**

```
index=web sourcetype=access_combined action=*
| transaction JSESSIONID
| search action=purchase
| eval durationMinutes = round(duration/60, 1)
| where durationMinutes > 1
| table JSESSIONID, clientip, action, durationMinutes, eventcount
```

> Step 11's `table` replaces the one from step 9 rather than adding to it:
> `duration` only has to survive as far as the `eval`.

**L6S3** — step 16, **Last 24 hours**

```
index=web sourcetype=access_combined
| transaction clientip
    startswith=(action="addtocart")
    endswith=(action="purchase")
    maxspan=30m maxpause=10m
| table clientip, JSESSIONID, product_name, action, duration, eventcount
```

> The constrained version, with `maxspan` and `maxpause` kept.

</details>

## Answers

<details>
<summary>Expand after attempting.</summary>

**Step 4** — Over **Last 24 hours**:

```
index=web sourcetype=access_combined action=*
| transaction JSESSIONID
| table JSESSIONID, clientip, action
```

**Step 5** — `transaction` collapses multi-valued fields to their distinct
values and sorts them. If you need the order, keep `_time` and the raw events,
or use `list()` with `stats`, which preserves input order.

**Step 9** —

```
index=web sourcetype=access_combined action=*
| transaction JSESSIONID
| table JSESSIONID, clientip, duration, eventcount, action
| search action=purchase
```

`duration` and `eventcount` are added by `transaction` itself, so they are
available to `table` without any `eval`. The two new columns go between
`clientip` and `action`, which is what "after `clientip`" asks for.

**Step 11** —

```
index=web sourcetype=access_combined action=*
| transaction JSESSIONID
| search action=purchase
| eval durationMinutes = round(duration/60, 1)
| where durationMinutes > 1
| table JSESSIONID, clientip, action, durationMinutes, eventcount
```

This `table` replaces the one from step 9 rather than adding to it: you are
displaying `durationMinutes` now, and `duration` only has to survive as far as
the `eval`.

**Step 14** —

```
index=web sourcetype=access_combined
| transaction clientip
    startswith=(action="addtocart")
    endswith=(action="purchase")
    maxspan=30m maxpause=10m
| table clientip, JSESSIONID, product_name, action, duration, eventcount
```

`product_name` arrives from the `hv_products.csv` automatic lookup you built
in Lab 1. If the column is empty, that lookup is the thing to go and check.

**Step 15** — Over this window it barely changes, if at all, because
`startswith` and `endswith` already close each journey and the generated
visits are short. In real data, an address that added to cart on Monday and
purchased on Friday would become a single transaction lasting days. The
constraints are what guarantee a "session" means anything.

**Step 18** — Both return the same sessions, and both scan the same events (a
few hundred). Measured runs sat within a few hundredths of a second of each
other.

| Search | Elapsed | scanCount |
| ------ | ------- | --------- |
| L6S1 (`transaction`) | under 0.2s | same |
| Step 17 (`stats`) | under 0.2s | same |

So this is not a speed argument, and you should not make one. `stats` wins
because it *streams*: it keeps one running row per `JSESSIONID` and emits as
it goes. `transaction` holds every open session in memory at once, and when it
runs out of room it discards the oldest ones and tells you nothing. At this
volume both are correct. At production volume only one of them is.

**Step 19** — `stats` usually wins, but only by a few hundredths of a second on
this dataset. Both scan the same events, because both have to read every event
before they can group anything.

That modest gap is worth dwelling on, because the usual advice is stated far
more strongly than the measurement supports at this scale. The reason to
prefer `stats` is not the fraction of a second it saves on a few hundred
events. It is that `transaction` holds every open group in memory and is
governed by configured caps on group size and count; when it hits them it drops
groups **silently**, returning an answer that is wrong rather than an error.
`stats` streams and has no such ceiling. So the argument is about correctness
at volume, not speed on a training set — and a lab dataset is exactly the wrong
place to go looking for the difference.

**Step 20** — `transaction` gave you the member events themselves in order,
and the `startswith`/`endswith` framing. `stats` gives you aggregates about
each group but not the events, and cannot express "begins with X".

</details>
