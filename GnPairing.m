(* ::Package:: *)

(*================================================================*)
(* GnPairing Code version 1.5.2                                    *)
(* F. Pan et al.                                                   *)
(* May 08, 2026: Original version                                  *)
(* Sept. 12, 2026: Absolute phases of the eigenvectors of Hp fixed. *)
(* F. Pan, L. Dai, updated on Dec. 8, 2026 *)
(*================================================================*)

BeginPackage["GnPairing`"];

GnPairing::usage =
  "GnPairing[p, k, S, epsilon, G] builds the Gn pairing Hamiltonian \
matrix. p is the number of levels, k the total number of pairs. \
S[i] gives the quasi-spin of level i, epsilon[i] its single-particle energy, \
and G[i,j] the pairing interaction matrix element. The function \
returns an Association with keys \"Hamiltonian\" and \"BasisVectors\".";

H::usage =
  "H[p,k] stores the Hamiltonian matrix constructed by GnPairing[p,k,S,epsilon,G].";

Begin["`Private`"];

(*================================================================*)
(* Main function                                                   *)
(*================================================================*)

GnPairing[
   p_Integer?Positive,
   k_Integer?NonNegative,
   S_Symbol,
   epsilon_Symbol,
   G_Symbol
   ] :=
 Module[
  {
   SS, u, W, n, current, gen, weights, encode, encodedW, index,
   precomputeSJ, rules, contrib, i, j, l, wi, key, keyNew, pos,
   sj, sl, val, diagList, diagRules, Hmat, reaped
   },

  SS = Table[-S[i], {i, p}];
  u = Table[2 S[i], {i, p}];

  Print["\n== GnPairing Hamiltonian Builder =="];

  (* ===================== *)
  (* Part 1: Basis         *)
  (* ===================== *)

  current = ConstantArray[0, p];

  gen[rem_, pos_] :=
   If[pos == p,
    If[rem <= u[[pos]],
     current[[pos]] = rem;
     Sow[SS + current];
     ],
    Do[
     If[i <= u[[pos]] && i <= rem,
      current[[pos]] = i;
      gen[rem - i, pos + 1];
      ],
     {i, 0, Min[rem, u[[pos]]]}
     ]
    ];

  reaped = Reap[gen[k, 1]];
  W = If[reaped[[2]] === {}, {}, First[reaped[[2]]]];
  n = Length[W];

  If[n == 0,
   Return[
    <|
     "Hamiltonian" -> SparseArray[{}, {0, 0}],
     "BasisVectors" -> {}
     |>
    ]
   ];

  Print["Dimension = ", n];

  (* ===================== *)
  (* Basis encoding        *)
  (* ===================== *)

  weights = FoldList[Times, 1, Most[u + 1]];
  encode[v_] := Dot[v - SS, weights];

  encodedW = encode /@ W;
  index = AssociationThread[encodedW -> Range[n]];

  (* ================================================= *)
  (* Part 2: Off-diagonal pairing matrix elements      *)
  (* ================================================= *)

  (* Precompute matrix elements of S+ and S-. *)

  precomputeSJ =
   Table[
    {
     Table[
      Sqrt[(S[kk] - x) (S[kk] + x + 1)],
      {x, -S[kk], S[kk]}
      ],
     Table[
      Sqrt[(S[kk] + x) (S[kk] - x + 1)],
      {x, -S[kk], S[kk]}
      ]
     },
    {kk, p}
    ];

  rules =
   Reap[
     Do[
      wi = W[[i]];
      key = encodedW[[i]];

      Do[
       If[wi[[l]] > -S[l] && wi[[j]] < S[j],

        keyNew = key + weights[[j]] - weights[[l]];
        pos = Lookup[index, keyNew, None];

        If[IntegerQ[pos] && 1 <= pos <= n,
         sj =
          precomputeSJ[[
           j, 1, Round[wi[[j]] + S[j] + 1]
           ]];

         sl =
          precomputeSJ[[
           l, 2, Round[wi[[l]] + S[l] + 1]
           ]];

         val = G[j, l] sj sl;

         Sow[{i, pos, val}];
         Sow[{pos, i, val}];
         ];
        ],
       {j, p}, {l, j + 1, p}
       ],
      {i, n}
      ]
     ][[2]];

  contrib = If[rules === {}, {}, First[rules]];

  (* ================================================= *)
  (* Part 3: Diagonal Hamiltonian matrix elements       *)
  (* ================================================= *)

  diagList =
   Table[
    Sum[
     2 epsilon[j] (W[[i, j]] + S[j]),
     {j, p}
     ] +
     Sum[
      G[j, j] (S[j] + W[[i, j]]) (S[j] - W[[i, j]] + 1),
      {j, p}
      ],
    {i, n}
    ];

  diagRules = Table[{i, i} -> diagList[[i]], {i, n}];

  (* ================================================= *)
  (* Part 4: Build the final Hamiltonian matrix         *)
  (* ================================================= *)

  Hmat =
   SparseArray[
    Join[
     (contrib /. {ii_, jj_, vv_} :> ({ii, jj} -> vv)),
     diagRules
     ],
    {n, n}
    ];

  Print["Matrix built successfully."];

  (* Store the Hamiltonian matrix for later access. *)
  H[p, k] = Hmat;

  (* Return the Hamiltonian matrix and basis vectors. *)
  <|
   "Hamiltonian" -> Hmat,
   "BasisVectors" -> W
   |>
  ];

End[];

EndPackage[];

(*================================================================*)
(* End of GnPairing.m                                              *)
(*================================================================*)
