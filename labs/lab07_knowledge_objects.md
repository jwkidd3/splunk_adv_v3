# Lab 7 — Working with Knowledge Objects

**Module 7 · Introduction to Knowledge Objects**

**App: `splunk_adv`.** Run every search and create every object in this app.

No new SPL. This lab is about the machinery every later lab depends on.

## Questions first

Answer before you start.

1. Which category does each object belong to — *data interpretation*,
   *data classification*, *data enrichment*, *normalization* or *datasets*?

   | Object | Category |
   | ------ | -------- |
   | A field alias | |
   | An event type | |
   | A lookup | |
   | A field extraction | |
   | A data model | |
   | A tag | |
   | A workflow action | |

2. You save a report and leave permissions alone. Who can see it? ________

3. Logged in with the **power** role, which sharing option is greyed out?
   ________

## Task 1 — Inventory what exists

4. Log in and switch to the **splunk_adv** app.

5. Open **Settings**. Everything under the **KNOWLEDGE** heading is an object
   manager.

   > Older material calls this "Settings → Knowledge". There is no menu item
   > with that name — it is the column heading above the group of links.

6. Click **All configurations**. Set **App** to *splunk_adv* and
   **Configuration source** to *Created in the App*. Then set **App** to *All*.

   Objects in the class app ________  In all apps ________

7. Set **Owner** to your own user name. These are the reports you saved in
   Labs 3 through 6, along with your Lab 1 lookups.

## Task 2 — Naming conventions

8. Over **Last 7 days**, find server errors in the store.

   ```
   index=web sourcetype=access_combined status>=500
   | stats count by status, host
   ```

9. Save it twice: once as **`OPS_Report_WebServerErrors`**, once as **`L7S1`**.

10. In **Settings → Searches, reports, and alerts**, type `OPS_` in the filter.

    Which name tells a colleague what the object is without opening it?
    ______________________

11. Now imagine three hundred objects in this list. Which name is findable?
    ______________________

## Task 3 — Permissions

12. Find `OPS_Report_WebServerErrors` and click **Edit → Edit Permissions**.

13. Note that **Display For** is **Owner** — the default for everything new.

14. Change it to **App**. A roles table appears.

    Roles with read before you tick anything ______________

    Tick **Read** for **Everyone**. Leave **Write** unticked.

15. Look at **All apps**. You can click it because you are signed in as
    `admin`. What would a user with only the **power** role see, and why?
    ______________________

16. Save.

## Task 4 — Why permissions matter in practice

17. In **All configurations**, set **Owner** to *Any*, **App** to *All* and
    **Configuration source** to *Visible in the App*, and filter on `products`.

    You should find the lookup definition and the automatic lookup bound to
    `access_combined`. (The CSV file itself is listed separately, under
    **Settings → Lookups → Lookup table files**.)

18. Open the row's **⋮** menu on that automatic lookup and choose
    **Permissions**.

    Shared to the app, or globally? ______________________

19. Suppose it had been left Private. Run this and predict what a *different*
    user would see:

    ```
    index=web sourcetype=access_combined action=purchase
    | stats count by product_name
    ```

    ______________________

## Task 5 — Clean up

20. Delete `L7S1`. Keep `OPS_Report_WebServerErrors`.

## Answers

<details>
<summary>Expand after attempting.</summary>

**Question 1** — Field alias: normalization. Event type: data classification.
Lookup: data enrichment. Field extraction: data interpretation. Data model:
datasets. Tag: normalization. Workflow action: data enrichment.

**Question 2** — Only you. New objects default to Display For: Owner.

**Question 3** — All Apps. Only admin can promote an object to global scope.

**Step 1** — | Object | Category |
| ------ | -------- |
| A field alias | Normalization |
| An event type | Data classification |
| A lookup | Data enrichment |
| A field extraction | Data interpretation |
| A data model | Datasets |
| A tag | Normalization |
| A workflow action | Data enrichment |

Tags and aliases sit together under normalization, which surprises people who
expect a tag to be classification. The test is what the object is *for*: a tag
makes different sources agree on a word, an event type groups events by
meaning.

**Step 2** — Only you. Everything new is **Private** — Display For is set to Owner — so a
report you save and leave alone is invisible to the rest of the class.

**Step 3** — **All apps**. The power role can share an object to an app, but only admin can
promote one to global.

**Step 10** — `OPS_Report_WebServerErrors`. `L7S1` does not contain `OPS_` and never
appears.

**Step 11** — The prefixed one. `OPS_Report_WebServerErrors` says who owns it, what it is
and what it covers, and one filter on `OPS_` collects the whole group.
`L7S1` is findable only by somebody who already knows it exists, which is
exactly the person who does not need to search for it.

**Step 14** — None: every box starts unticked, so until you tick **Read** the
report is shared to the app but granted to no role. The owner keeps access.

**Step 15** — **All apps** is unavailable to the power role. Only admin can
promote an object to global scope.

**Step 18** — Shared to the app — **This app only**, which is what Lab 1 step 21 had you
set. Not global.

App scope is enough here because everything that depends on it lives in the
same app, including the data model you build in Lab 13. That is also the trap:
build that model in Search & Reporting instead and the lookup is invisible to
it, so `product_name` and `categoryId` come back empty with no error.

**Step 19** — The search runs without error and returns no rows: `stats by`
drops events with no `product_name`, and the enrichment never happened. No
error, no warning — just a quietly wrong answer. This is why a
privately scoped lookup is worse than a broken one.

</details>
