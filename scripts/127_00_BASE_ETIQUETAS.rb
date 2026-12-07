#==============================================================================
# ■ 00 - BASE_ETIQUETAS
#------------------------------------------------------------------------------
# UTILIDAD COMUN. Va PRIMERO en el editor de scripts, antes de todos los modulos.
#
# Lee las etiquetas de las notas de la base de datos. El formato oficial usa
# corchetes cuadrados:
#     [tipo:Fuego]      [nivel:5]      [ia_manual]
#
# Todos los modulos leen las notas a traves de este script, asi que el formato
# de las etiquetas se cambia en un solo lugar.
#
# COMPATIBILIDAD: mientras ACEPTAR_FORMATO_VIEJO sea true, tambien se siguen
# leyendo las etiquetas antiguas (con signos menor y mayor en lugar de
# corchetes). Asi tus notas actuales siguen funcionando mientras las migras.
# Cuando termines de migrarlas, ponelo en false.
#
# COMO AGREGAR UNA ETIQUETA NUEVA EN TUS PROPIOS SCRIPTS:
#     Etiquetas.leer(nota, "nombre")          texto de [nombre:valor], o nil
#     Etiquetas.leer_int(nota, "nombre")      numero entero, o nil
#     Etiquetas.todas(nota, "nombre")         lista con todas las apariciones
#     Etiquetas.flag?(nota, "nombre")         true si existe [nombre]
#==============================================================================

module Etiquetas
  ACEPTAR_FORMATO_VIEJO = false

  NUM = '(\d+)'

  def self.abre
    ACEPTAR_FORMATO_VIEJO ? '[\[<]' : '\['
  end

  def self.cierra
    ACEPTAR_FORMATO_VIEJO ? '[\]>]' : '\]'
  end

  # Expresion regular de una etiqueta con valor: [nombre:valor]
  # "valor" es el patron del valor (con un grupo de captura); por defecto, texto libre.
  def self.re(nombre, valor = nil)
    valor ||= '([^\]>]*?)'
    @cache ||= {}
    @cache[[nombre, valor]] ||= Regexp.new(
      abre + '\s*' + nombre + '\s*:\s*' + valor + '\s*' + cierra,
      Regexp::IGNORECASE)
  end

  # Expresion regular de una etiqueta sin valor: [nombre]
  def self.flag_re(nombre)
    @cache ||= {}
    @cache[[nombre, :flag]] ||= Regexp.new(
      abre + '\s*' + nombre + '\s*' + cierra, Regexp::IGNORECASE)
  end

  def self.leer(nota, nombre, valor = nil)
    nota.to_s =~ re(nombre, valor) ? $1.strip : nil
  end

  def self.leer_int(nota, nombre)
    v = leer(nota, nombre, NUM)
    v ? v.to_i : nil
  end

  # Todas las apariciones (por ejemplo, dos etiquetas de tipo en un mismo actor)
  def self.todas(nota, nombre)
    nota.to_s.scan(re(nombre)).map { |m| m[0].to_s.strip }.reject { |t| t.empty? }
  end

  def self.flag?(nota, nombre)
    nota.to_s =~ flag_re(nombre) ? true : false
  end
end
