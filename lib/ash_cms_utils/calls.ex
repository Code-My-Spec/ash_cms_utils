defmodule AshCmsUtils.Calls do
  @moduledoc """
  The remote calls and keyword options in a compiled module, read from the
  expanded code its BEAM file keeps as debug info. Aliases, imports and pipes
  are resolved there, so `Repo.all(q)` under `alias MyApp.Repo` and
  `q |> Ash.read!()` both read as the call they are.
  """

  @type call :: %{
          module: module(),
          function: atom(),
          args: [Macro.t()],
          line: pos_integer() | nil
        }

  @type t :: %{file: String.t() | nil, calls: [call()], keywords: [{atom(), term(), integer()}]}

  @doc """
  The calls in `module`, with the source file (relative to the project), or
  `:error` when the module was compiled without debug info.

  `keywords` are the literal keyword pairs anywhere in it, with the line of the
  call they are passed to.
  """
  @spec read(module()) :: {:ok, t()} | :error
  def read(module) do
    with path when is_list(path) <- :code.which(module),
         {:ok, {_, [debug_info: {:debug_info_v1, backend, data}]}} <-
           :beam_lib.chunks(path, [:debug_info]),
         {:ok, info} <- backend.debug_info(:elixir_v1, module, data, []) do
      {calls, keywords} = walk(info.definitions)
      {:ok, %{file: info[:relative_file] || info[:file], calls: calls, keywords: keywords}}
    else
      _ -> :error
    end
  end

  defp walk(definitions) do
    # A clause is `{meta, args, guards, body}`, which is not itself AST.
    bodies =
      for {_name, _kind, _meta, clauses} <- definitions,
          {_clause_meta, args, guards, body} <- clauses,
          do: [args, guards, body]

    # Walked in source order; a keyword list has no line of its own, so it
    # takes the last line seen before it.
    {_ast, {calls, keywords, _line}} =
      Macro.prewalk(bodies, {[], [], nil}, fn
        {{:., _, [module, function]}, meta, args} = node, {calls, keywords, line}
        when is_atom(module) and is_atom(function) and is_list(args) ->
          call = %{module: module, function: function, args: args, line: meta[:line]}
          {node, {[call | calls], keywords, meta[:line] || line}}

        {_, meta, _} = node, {calls, keywords, line} when is_list(meta) ->
          {node, {calls, keywords, meta[:line] || line}}

        list, {calls, keywords, line} when is_list(list) ->
          pairs = for {key, value} <- list, is_atom(key), do: {key, value, line}
          {list, {calls, Enum.reverse(pairs) ++ keywords, line}}

        node, acc ->
          {node, acc}
      end)

    {Enum.reverse(calls), Enum.reverse(keywords)}
  end

  @doc "Whether `arg` is a literal keyword list or map (no variable in its keys)."
  @spec literal_options?(Macro.t()) :: boolean()
  def literal_options?(arg) when is_list(arg),
    do: Enum.all?(arg, &match?({key, _} when is_atom(key), &1))

  def literal_options?({:%{}, _, pairs}) when is_list(pairs), do: true
  def literal_options?(_), do: false

  @doc "Whether `arg` is a literal keyword list with `key` in it."
  @spec has_key?(Macro.t(), atom()) :: boolean()
  def has_key?(arg, key) when is_list(arg), do: Enum.any?(arg, &match?({^key, _}, &1))
  def has_key?(_arg, _key), do: false
end
