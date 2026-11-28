# Minimum Spanning Tree (MST)

- Removing one edge from ST will make it disconnected.
- Adding one edge to the ST will create loop.
- If each edge has distinct weight then there will only be one unique MST.
- A complete directed graph can have n<sup>n - 2</sup> no of ST.
- Every connected and undirected graph has atleast one ST.
- Disconnected graph doesn't have a ST.
- From a complete graph by removing max (e - n + 1) edges we can construct ST.

## Prim's Algorithm

- Pick an arbitrary node and add it to visited list.
- Check all unvisited nodes reachable from visited list nodes and pick the anyone with least weight and add it to ST with that weight.
- Repeat step 2 untill all nodes are visited.

## Kruskal's Algorithm

- Select min weight edge such that it don't create cycle in result tree and add it to graph.
- Repeat step 1 untill all nodes are visited.