import { resolve } from 'node:path';
import { defineConfig, loadEnv } from 'vite';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '');
  return {
    root: 'web',
    plugins: [tailwindcss()],
    build: {
      outDir: '../dist/web',
      emptyOutDir: true,
      rollupOptions: {
        // One HTML entry per page so each team owns its own files xd
        input: {
          index: resolve(import.meta.dirname, 'web/index.html'),
          agendar: resolve(import.meta.dirname, 'web/agendar.html'),
          comprobante: resolve(import.meta.dirname, 'web/comprobante.html'),
          'mis-citas': resolve(import.meta.dirname, 'web/mis-citas.html'),
          medico: resolve(import.meta.dirname, 'web/medico.html'),
          recepcion: resolve(import.meta.dirname, 'web/recepcion.html'),
          caja: resolve(import.meta.dirname, 'web/caja.html'),
          admin: resolve(import.meta.dirname, 'web/admin.html'),
          login: resolve(import.meta.dirname, 'web/login.html'),
          // Final front (3rd delivery), built role by role after each canvas is approved.
          'final/index': resolve(import.meta.dirname, 'web/final/index.html'),
          'final/iniciar-sesion': resolve(import.meta.dirname, 'web/final/iniciar-sesion.html'),
          'final/crear-cuenta': resolve(import.meta.dirname, 'web/final/crear-cuenta.html'),
          'final/solo-red': resolve(import.meta.dirname, 'web/final/solo-red.html'),
          'final/cambiar-contrasena': resolve(import.meta.dirname, 'web/final/cambiar-contrasena.html'),
          'final/pagar-linea-captura': resolve(import.meta.dirname, 'web/final/pagar-linea-captura.html'),
          'final/paciente/agendar-comprobante': resolve(import.meta.dirname, 'web/final/paciente/agendar-comprobante.html'),
          'final/paciente/agendar-revision': resolve(import.meta.dirname, 'web/final/paciente/agendar-revision.html'),
          'final/paciente/agendar': resolve(import.meta.dirname, 'web/final/paciente/agendar.html'),
          'final/paciente/cancelar': resolve(import.meta.dirname, 'web/final/paciente/cancelar.html'),
          'final/paciente/citas': resolve(import.meta.dirname, 'web/final/paciente/citas.html'),
          'final/paciente/comprar-servicios': resolve(import.meta.dirname, 'web/final/paciente/comprar-servicios.html'),
          'final/paciente/consulta-incompleta': resolve(import.meta.dirname, 'web/final/paciente/consulta-incompleta.html'),
          'final/paciente/inicio': resolve(import.meta.dirname, 'web/final/paciente/inicio.html'),
          'final/paciente/menor': resolve(import.meta.dirname, 'web/final/paciente/menor.html'),
          'final/paciente/menores': resolve(import.meta.dirname, 'web/final/paciente/menores.html'),
          'final/paciente/mis-datos': resolve(import.meta.dirname, 'web/final/paciente/mis-datos.html'),
          'final/paciente/reembolsos': resolve(import.meta.dirname, 'web/final/paciente/reembolsos.html'),
          'final/paciente/servicios-comprobante': resolve(import.meta.dirname, 'web/final/paciente/servicios-comprobante.html'),
          'final/paciente/servicios-horario': resolve(import.meta.dirname, 'web/final/paciente/servicios-horario.html'),
          'final/paciente/servicios-revision': resolve(import.meta.dirname, 'web/final/paciente/servicios-revision.html'),
          'final/paciente/servicios': resolve(import.meta.dirname, 'web/final/paciente/servicios.html'),
          'final/medico/agenda': resolve(import.meta.dirname, 'web/final/medico/agenda.html'),
          'final/medico/bitacora': resolve(import.meta.dirname, 'web/final/medico/bitacora.html'),
          'final/medico/consulta': resolve(import.meta.dirname, 'web/final/medico/consulta.html'),
          'final/medico/consultas': resolve(import.meta.dirname, 'web/final/medico/consultas.html'),
          'final/medico/expediente': resolve(import.meta.dirname, 'web/final/medico/expediente.html'),
          'final/medico/perfil': resolve(import.meta.dirname, 'web/final/medico/perfil.html'),
          'final/medico/receta': resolve(import.meta.dirname, 'web/final/medico/receta.html'),
          'final/medico/recetas': resolve(import.meta.dirname, 'web/final/medico/recetas.html'),
          'final/medico/solicitud': resolve(import.meta.dirname, 'web/final/medico/solicitud.html'),
          'final/medico/solicitudes': resolve(import.meta.dirname, 'web/final/medico/solicitudes.html'),
        },
      },
    },
    server: { proxy: { '/api': `http://localhost:${env.PORT || 3000}` } },
  };
});
