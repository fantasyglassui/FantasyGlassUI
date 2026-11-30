## 13.5.20

- Starcut portraits: 13.5.19 sized the 3D model to S/sqrt(2), the diamond's own side, not the largest square inside
  it, so its corners stuck out past the diamond. The largest square inside a diamond S across is S/2 (its corners touch
  the diamond's sides): back to S/4 in from each edge.
