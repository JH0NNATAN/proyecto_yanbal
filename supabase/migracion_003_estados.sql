-- Solo se permite avanzar un estado a la vez:
-- Recibido -> Verificado -> En Preparación -> Despachado
create or replace function public.validar_cambio_estado()
returns trigger language plpgsql as $$
begin
  if new.estado is distinct from old.estado then
    if not (
         (old.estado = 'Recibido'       and new.estado = 'Verificado')
      or (old.estado = 'Verificado'     and new.estado = 'En Preparación')
      or (old.estado = 'En Preparación' and new.estado = 'Despachado')
    ) then
      raise exception 'Cambio de estado no permitido: % → %', old.estado, new.estado;
    end if;
  end if;
  return new;
end $$;

drop trigger if exists t_validar_cambio_estado on public.pedidos;
create trigger t_validar_cambio_estado
  before update on public.pedidos
  for each row execute function public.validar_cambio_estado();