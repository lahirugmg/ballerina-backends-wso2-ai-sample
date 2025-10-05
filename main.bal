import ballerina/http;
import ballerina/lang.array;
import ballerina/log;
import ballerina/time;

configurable string ehrServiceTitle = "EHR Service";
configurable string ehrServiceDescription = "Demo API offering patient summaries, lab retrieval, and medication order drafts.";
configurable string ehrAllowOrigins = "*";

// In-memory demo data
map<PatientSummary> patientSummaries = {
    "12345": {
        demographics: {
            name: "Jordan Matthews",
            age: 62,
            gender: "female",
            mrn: "12345"
        },
        problems: ["Type 2 diabetes mellitus", "CKD stage 3", "Hypertension"],
        medications: ["Metformin 1000 mg BID", "Lisinopril 20 mg daily"],
        vitals: {
            systolic: 128,
            diastolic: 78,
            heart_rate: 72,
            weight_kg: 82.5d,
            updated_at: [1726135500, 0.0d] // 2024-09-12 09:45:00 UTC
        },
        last_a1c: 7.4d,
        last_egfr: 54.0d
    },
    "12873": {
        demographics: {
            name: "Avery Patel",
            age: 58,
            gender: "female",
            mrn: "12873"
        },
        problems: ["Type 2 diabetes mellitus", "Chronic kidney disease stage 3", "Hypertension"],
        medications: ["Metformin 1000 mg BID", "Losartan 50 mg daily"],
        vitals: {
            systolic: 132,
            diastolic: 82,
            heart_rate: 76,
            weight_kg: 79.8d,
            updated_at: [1757671300, 0.0d] // 2025-09-12 09:15:00 UTC
        },
        last_a1c: 8.2d,
        last_egfr: 44.0d
    }
};

map<LabValue[]> patientLabs = {
    "12345": [
        {
            name: "HbA1c",
            value: 7.4d,
            unit: "%",
            collected_at: [1725962200, 0.0d] // 2024-09-10 08:30:00 UTC
        },
        {
            name: "HbA1c",
            value: 7.8d,
            unit: "%",
            collected_at: [1717574200, 0.0d] // 2024-06-05 08:30:00 UTC
        },
        {
            name: "eGFR",
            value: 54.0d,
            unit: "mL/min/1.73m2",
            collected_at: [1725962500, 0.0d] // 2024-09-10 08:35:00 UTC
        },
        {
            name: "eGFR",
            value: 58.0d,
            unit: "mL/min/1.73m2",
            collected_at: [1710486900, 0.0d] // 2024-03-15 08:35:00 UTC
        },
        {
            name: "LDL",
            value: 82d,
            unit: "mg/dL",
            collected_at: [1725184800, 0.0d] // 2024-09-01 08:00:00 UTC
        }
    ],
    "12873": [
        {
            name: "HbA1c",
            value: 8.2d,
            unit: "%",
            collected_at: [1757059200, 0.0d] // 2025-09-05 08:00:00 UTC
        },
        {
            name: "HbA1c",
            value: 8.6d,
            unit: "%",
            collected_at: [1748757000, 0.0d] // 2025-06-02 08:10:00 UTC
        },
        {
            name: "HbA1c",
            value: 8.9d,
            unit: "%",
            collected_at: [1740787500, 0.0d] // 2025-03-03 08:05:00 UTC
        },
        {
            name: "eGFR",
            value: 44.0d,
            unit: "mL/min/1.73m2",
            collected_at: [1757670900, 0.0d] // 2025-09-12 07:55:00 UTC
        },
        {
            name: "eGFR",
            value: 46.0d,
            unit: "mL/min/1.73m2",
            collected_at: [1748755800, 0.0d] // 2025-06-09 07:50:00 UTC
        },
        {
            name: "eGFR",
            value: 48.0d,
            unit: "mL/min/1.73m2",
            collected_at: [1740786300, 0.0d] // 2025-03-10 07:45:00 UTC
        }
    ]
};

function splitString(string str, string delimiter) returns string[] {
    string[] parts = [];
    string remaining = str;
    int? delimiterIndex = remaining.indexOf(delimiter);
    
    while delimiterIndex is int {
        string part = remaining.substring(0, delimiterIndex);
        parts.push(part);
        remaining = remaining.substring(delimiterIndex + delimiter.length());
        delimiterIndex = remaining.indexOf(delimiter);
    }
    
    if remaining.length() > 0 {
        parts.push(remaining);
    }
    
    return parts;
}

service / on new http:Listener(8001) {

    // Get patient summary endpoint
    resource function get patients/[string patientId]/summary() returns PatientSummary|http:NotFound {
        log:printInfo(string `GET /patients/${patientId}/summary`);

        PatientSummary? summary = patientSummaries[patientId];
        if summary is () {
            log:printError(string `Patient not found: ${patientId}`);
            return http:NOT_FOUND;
        }

        log:printInfo(string `Returning summary for patient_id=${patientId} (problems=${summary.problems.toString()})`);
        return summary;
    }

    // Get patient labs endpoint
    resource function get patients/[string patientId]/labs(string? names = (), int? last_n = ()) returns LabResponse|http:NotFound {
        log:printInfo(string `GET /patients/${patientId}/labs names=${names.toString()} last_n=${last_n.toString()}`);

        LabValue[]? labHistory = patientLabs[patientId];
        if labHistory is () {
            log:printError(string `Patient not found or no lab history: ${patientId}`);
            return http:NOT_FOUND;
        }

        LabValue[] filtered = labHistory.clone();

        // Filter by lab names if provided
        if names is string {
            string[] allowedNames = [];
            string[] namesList = splitString(names, ",");
            foreach string name in namesList {
                string trimmedName = name.trim();
                if trimmedName.length() > 0 {
                    allowedNames.push(trimmedName.toLowerAscii());
                }
            }

            if allowedNames.length() > 0 {
                LabValue[] nameFiltered = [];
                foreach LabValue lab in filtered {
                    string labNameLower = lab.name.toLowerAscii();
                    foreach string allowedName in allowedNames {
                        if labNameLower == allowedName {
                            nameFiltered.push(lab);
                            break;
                        }
                    }
                }
                filtered = nameFiltered;
            }
        }

        // Sort by collection date (newest first)
        LabValue[] sortedLabs = filtered.sort(array:DESCENDING, lab => lab.collected_at[0]);

        // Limit to last N results if specified
        if last_n is int && last_n > 0 {
            int endIndex = last_n < sortedLabs.length() ? last_n : sortedLabs.length();
            sortedLabs = sortedLabs.slice(0, endIndex);
        }

        LabResponse response = {
            patient_id: patientId,
            labs: sortedLabs
        };

        log:printInfo(string `Returning ${sortedLabs.length()} labs for patient_id=${patientId}`);
        return response;
    }

    // Create medication order endpoint
    resource function post orders/medication(@http:Payload MedicationOrder medicationOrder) returns OrderResponse|http:Created {
        log:printInfo(string `POST /orders/medication patient_id=${medicationOrder.patient_id} medication=${medicationOrder.medication}`);

        // Generate a draft order ID using current time
        time:Utc currentTime = time:utcNow();
        string orderId = string `draft-${currentTime[0]}`;

        OrderResponse response = {
            order_id: orderId,
            status: "draft created"
        };

        log:printInfo(string `Draft medication order created id=${orderId}`);
        return response;
    }
}