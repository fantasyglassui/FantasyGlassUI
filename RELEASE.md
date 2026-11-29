## 13.5.5

- Planner: works with Questie 12.16, whose TOC says `X-QuestieDB-Contract: 5` (its quest database moved into
  the QuestieDB add-on). Everything the planner reads keeps its name and shape there, so contract 5 is accepted
  as well as 4; before, the planner took Questie as changed and planned only the quests in your log.
