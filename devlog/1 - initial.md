# Initial IDEA

Mobile phone keyboards are pretty terrible and small. 
We can fix this by using a lattice structure. 
A swipe from one point to another point in the lattice in a particular direction
can be assigned a letter, and each swipe is like typing a letter.

Hotreloading is a godsend, can't fathom assembling the UI without it.
I mainly copied it off here: (https://zylinski.se/posts/hot-reload-gameplay-code/).
I'll try to get this set up ASAP for all my future projects too. 
Might be worth cleaning up the code for it as well.

I'm trying to optimally place the letters, and it's very difficult. 
I want to spell out as many words as possible using linear chains. 
Potentially I'll need to download a dictionary of every word, their frequencies, and then 
    come up with a network that allows the most frequent words to be chained.

```
penalty := 0
for word in dictionary {
    penalty += compute_penalty(edges, word)
}
```

How tf do I figure out how to make a better arrangement?
Maybe I swap an edge randomly and then if it got a better penalty, then 
we keep the new network?
This is all I can think to do right now. 
Could multithread this too. 
Sounds like fun

```ts
// Dont need an AI to write the slop, I can do it myself
let items = []
for (let i = 0; i <= list.length - 3; i += 3) {
    let word = list[i + 1];
    word = word.toLowerCase()
    const frequency = list[i + 2];
    if (frequency.includes("(")) { continue }
    if (word.includes(".")) { continue; }
    const num = parseInt(frequency)
    if (isNaN(num)) { continue; }
    items.push({ word, frequency: num })
}
items = items.slice(1)
console.log({ thing: items.map(v => v.word + " " + v.frequency).join("\n") });
```


