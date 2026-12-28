**Idea Notes:**



Reviewer Agent understands the user's requirement in brain\_dump.md and write it’s understandings in it own words to understanding.md.

understanding.md should explain in simple plain language, containing what it understood + plus doubts. Doubts will be caried to specclaw: interview again.





/specclaw: interview-me is a skill

Never runs on its own (auto). You have to type the command (/specclaw: interview-me) to trigger it.

It posts a numbered round of questions (Q1, Q2, and so on) as a normal message in claude session in simple plain language with no technical jargon.

Each question has a recommended answer along with some other alternative answers. You reply "yes" for recommended answer, choose an alternative option provided or type your own.

It does not use Claude's popup question picker. It should be prohibited, because pickers push pre-set multiple-choice answers.

Questions can go beyond one round, until it has everything required without assumptions (assumptions are prohibited).



brain dump user's context (requirement).

A subagent reviewer with no context and no memory and knows nothing about the conversation, reads the brain\_dump.md and try to explain in its own words in understanding.md.

Let AI explain in their own word, so that user can confirm whether it understood the requirement or not.

