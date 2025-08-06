
import root from '../root.js';
import { set_building, set_prerendering } from '__sveltekit/environment';
import { set_assets } from '__sveltekit/paths';
import { set_manifest, set_read_implementation } from '__sveltekit/server';
import { set_private_env, set_public_env, set_safe_public_env } from '../../../node_modules/@sveltejs/kit/src/runtime/shared-server.js';

export const options = {
	app_template_contains_nonce: false,
	csp: {"mode":"auto","directives":{"upgrade-insecure-requests":false,"block-all-mixed-content":false},"reportOnly":{"upgrade-insecure-requests":false,"block-all-mixed-content":false}},
	csrf_check_origin: true,
	embedded: false,
	env_public_prefix: 'PUBLIC_',
	env_private_prefix: '',
	hash_routing: false,
	hooks: null, // added lazily, via `get_hooks`
	preload_strategy: "modulepreload",
	root,
	service_worker: false,
	templates: {
		app: ({ head, body, assets, nonce, env }) => "<!doctype html>\n<html lang=\"en\">\n\n<head>\n  <meta charset=\"utf-8\" />\n  <meta name=\"viewport\" content=\"width=device-width,initial-scale=1.0\" />\n  <meta name=\"theme-color\" content=\"#333333\" />\n\n  <link rel=\"manifest\" href=\"/manifest.json\" crossorigin=\"use-credentials\" />\n  <link rel=\"icon\" type=\"image/png\" href=\"/favicon.ico\" />\n  <link rel=\"icon\" type=\"image/png\" sizes=\"32x32\" href=\"/logo-32.png\" />\n  <link rel=\"stylesheet\" href=\"https://cdn.plyr.io/3.7.3/plyr.css\" />\n\n  <link rel=\"manifest\" href=\"/manifest.json\" crossorigin=\"use-credentials\" />\n  <link rel=\"icon\" type=\"image/png\" href=\"/favicon.ico\" />\n  <link rel=\"icon\" type=\"image/png\" sizes=\"32x32\" href=\"/logo-32.png\" />\n  <link rel=\"stylesheet\" href=\"https://cdn.plyr.io/3.7.3/plyr.css\" />\n  <link rel=\"stylesheet\" href=\"https://assets.cdn.clsrio.com/carbon.css\" />\n\n  <script defer src=\"https://umami.hz.classroomio.com/script.js\"\n    data-website-id=\"80a9544a-4dda-4c91-b62f-b6be7a8a3b5c\"></script>\n\n  <script src=\"https://cdn.plyr.io/3.7.3/plyr.js\"></script>\n\n  " + head + "\n</head>\n\n<body data-sveltekit-preload-data=\"hover\" class=\"\">\n  <div style=\"display: contents\">" + body + "</div>\n</body>\n\n</html>\n",
		error: ({ status, message }) => "<div class=\"error-container\">\n  <div class=\"error-content\">\n    <img src=\"/logo-512.png\" class=\"logo\" alt=\"ClassroomIO - Logo\" />\n    <h2>Something unexpected occured.</h2>\n    <p>\n      Don't worry, your learning is safe. It isn't your fault, it is ours. We have gotten the error\n      notification and will push a fix ASAP. In the meantime, take a short break and come back a bit\n      later.\n    </p>\n    <a href=\"mailto:support@classroomio.com\">Contact Us</a>\n  </div>\n\n  <div class=\"error-icon\">\n    <img src=\"/500-error.svg\" alt=\"Error\" />\n  </div>\n</div>\n\n<style>\n  body {\n    margin: 0;\n  }\n  .error-container {\n    max-width: 964px;\n    margin: auto;\n    display: flex;\n    flex-direction: column-reverse;\n    align-items: center;\n    justify-content: center;\n    height: 100vh;\n    width: 100vw;\n    padding: 0;\n  }\n\n  :global(.dark) .error-container {\n    background-color: black;\n  }\n\n  .error-content {\n    padding: 0.5rem;\n    width: 100%;\n  }\n\n  .error-content h2 {\n    width: 100%;\n    font-size: 1.125rem;\n    font-weight: 500;\n  }\n\n  .error-content p {\n    width: 100%;\n    font-size: 1rem;\n    font-weight: 400;\n    margin: 1.5rem 0;\n    color: rgb(75, 85, 99);\n  }\n\n  :global(.dark) .error-content p {\n    color: white;\n  }\n\n  .error-content .logo {\n    width: 5rem;\n  }\n\n  .error-content a {\n    background-color: rgb(29, 78, 216);\n    padding: 0.75rem 2.25rem;\n    border-radius: 0.75rem;\n    color: white;\n    margin-top: 0.75rem;\n    transition: all 0.2s;\n    display: inline-block;\n  }\n\n  .error-content a:hover {\n    background-color: rgb(30, 58, 138);\n    text-decoration: none;\n  }\n\n  .error-icon {\n    width: 18rem;\n    display: flex;\n    align-items: center;\n    justify-content: center;\n  }\n\n  @media (min-width: 768px) {\n    .error-content {\n      width: 90%;\n    }\n  }\n\n  @media (min-width: 1024px) {\n    .error-container {\n      flex-direction: row;\n    }\n\n    .error-content {\n      width: 50%;\n    }\n\n    .error-content h2 {\n      font-size: 1.875rem;\n      font-weight: 400;\n    }\n\n    .error-icon {\n      width: 50%;\n    }\n  }\n</style>\n"
	},
	version_hash: "osjuib"
};

export async function get_hooks() {
	let handle;
	let handleFetch;
	let handleError;
	let handleValidationError;
	let init;
	({ handle, handleFetch, handleError, handleValidationError, init } = await import("../../../src/hooks.server.ts"));

	let reroute;
	let transport;
	

	return {
		handle,
		handleFetch,
		handleError,
		handleValidationError,
		init,
		reroute,
		transport
	};
}

export { set_assets, set_building, set_manifest, set_prerendering, set_private_env, set_public_env, set_read_implementation, set_safe_public_env };
