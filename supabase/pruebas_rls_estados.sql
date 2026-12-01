begin;

select set_config('request.jwt.claims',
  json_build_object(
    'sub', (select id from public.perfiles where correo = 'consultora.demo@example.com'),
    'role', 'authenticated')::text,
  true);

set local role authenticated;

do $$
declare
  v_visibles int;
  v_filas int;
begin
  select count(*) into v_visibles from public.pedidos;
  update public.pedidos set estado = 'Despachado';
  get diagnostics v_filas = row_count;
  raise exception 'RESULTADO -> pedidos visibles de la consultora: %, filas que pudo modificar: % (esperado 0)',
    v_visibles, v_filas;
end $$;

rollback;