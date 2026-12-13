const fs = require("node:fs");
const path = require("node:path");

const hashes = JSON.parse(
    fs.readFileSync(
        path.join(__dirname, "csp-script-hashes.json"),
        "utf8"
    )
);

if (!Array.isArray(hashes) ||
    hashes.some(h => !/^sha256-[A-Za-z0-9+/]{43}=$/.test(h))) {
    throw new Error("Hashes CSP invalidos");
}

const directives = {
    defaultSrc: ["'self'"],
    scriptSrc: [
        "'self'",
        ...hashes.map(hash => "'" + hash + "'")
    ],
    scriptSrcAttr: ["'none'"],
    styleSrc: ["'self'", "'unsafe-inline'"],
    imgSrc: ["'self'", "data:", "blob:"],
    fontSrc: ["'self'", "data:"],
    connectSrc: ["'self'"],
    objectSrc: ["'none'"],
    baseUri: ["'self'"],
    frameAncestors: ["'self'"],
    formAction: ["'self'"],
    upgradeInsecureRequests: null
};

function replaceExactlyOnce(content, original, replacement) {

    if (content.split(original).length !== 2) {
        throw new Error(
            "No se encontro exactamente una coincidencia: " +
            original
        );
    }

    return content.replace(original, replacement);
}

const files = [
    {
        path: "/juice-shop/server.ts",
        corsOptions: "app.options('*', cors())",
        corsUse: "app.use(cors())",
        corsOptionsNew: "app.options('*', cors({ origin: false }))",
        corsUseNew: "app.use(cors({ origin: false }))",
        helmetCall: "app.use(helmet.noSniff())",
        helmetName: "helmet"
    },
    {
        path: "/juice-shop/build/server.js",
        corsOptions: "app.options('*', (0, cors_1.default)());",
        corsUse: "app.use((0, cors_1.default)());",
        corsOptionsNew:
            "app.options('*', (0, cors_1.default)({ origin: false }));",
        corsUseNew:
            "app.use((0, cors_1.default)({ origin: false }));",
        helmetCall: "app.use(helmet_1.default.noSniff());",
        helmetName: "helmet_1.default"
    }
];

console.log("=== REMEDIACION JUICE SHOP ===");

for (const file of files) {

    console.log("Procesando:", file.path);

    let content = fs.readFileSync(file.path, "utf8");

    content = replaceExactlyOnce(
        content,
        file.corsOptions,
        file.corsOptionsNew
    );

    content = replaceExactlyOnce(
        content,
        file.corsUse,
        file.corsUseNew
    );

    const policy = JSON.stringify({
        useDefaults: false,
        directives
    });

    const csp =
        "app.use(" +
        file.helmetName +
        ".contentSecurityPolicy(" +
        policy +
        "));";

    content = replaceExactlyOnce(
        content,
        file.helmetCall,
        csp + "\n    " + file.helmetCall
    );

    fs.writeFileSync(file.path, content);

    console.log("OK: CORS restringido.");
    console.log("OK: CSP implementado.");
}

console.log("RESULTADO: REMEDIACION APLICADA");
