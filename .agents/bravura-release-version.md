# Bravura release versions repeat the number

JSON-P fork releases use `1.1.6.N-bravura-N`. The number after `1.1.6.` and the number after `bravura-` must be the same.

- Correct: `1.1.6.4-bravura-4`, `1.1.6.7-bravura-7`
- Wrong: `1.1.6.4-bravura-5`

Do not bump only the `bravura-` suffix. The next release after `1.1.6.4-bravura-4` is `1.1.6.5-bravura-5`, unless the user names a later matching pair such as `1.1.6.7-bravura-7`.
