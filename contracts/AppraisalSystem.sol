// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ZamaEthereumConfig} from "@fhevm/solidity/config/ZamaConfig.sol";
import {FHE} from "@fhevm/solidity/lib/FHE.sol";
import {euint32} from "@fhevm/solidity/lib/FHE.sol";

// property appraisal with encrypted valuations
contract AppraisalSystem is ZamaEthereumConfig {
    using FHE for euint32;
    
    struct AppraisalRequest {
        address requester;
        string propertyId;
        uint256 requestedAt;
        bool completed;
    }
    
    struct Appraisal {
        address appraiser;
        string propertyId;
        euint32 value;       // encrypted appraisal value
        uint256 appraisedAt;
    }
    
    mapping(uint256 => AppraisalRequest) public requests;
    mapping(uint256 => Appraisal[]) public appraisals;
    mapping(string => euint32) public finalValues;  // aggregated final value
    uint256 public requestCounter;
    
    event RequestCreated(uint256 indexed requestId, address requester);
    event AppraisalSubmitted(uint256 indexed requestId, address appraiser);
    event AppraisalFinalized(string indexed propertyId);
    
    function createRequest(string memory propertyId) external returns (uint256 requestId) {
        requestId = requestCounter++;
        requests[requestId] = AppraisalRequest({
            requester: msg.sender,
            propertyId: propertyId,
            requestedAt: block.timestamp,
            completed: false
        });
        emit RequestCreated(requestId, msg.sender);
    }
    
    function submitAppraisal(
        uint256 requestId,
        euint32 encryptedValue
    ) external {
        AppraisalRequest storage request = requests[requestId];
        require(!request.completed, "Request completed");
        
        appraisals[requestId].push(Appraisal({
            appraiser: msg.sender,
            propertyId: request.propertyId,
            value: encryptedValue,
            appraisedAt: block.timestamp
        }));
        
        emit AppraisalSubmitted(requestId, msg.sender);
    }
    
    function finalizeAppraisal(uint256 requestId) external {
        AppraisalRequest storage request = requests[requestId];
        require(request.requester == msg.sender, "Not requester");
        
        // aggregate appraisals (simplified)
        if (appraisals[requestId].length > 0) {
            euint32 sum = appraisals[requestId][0].value;
            for (uint256 i = 1; i < appraisals[requestId].length; i++) {
                sum = sum.add(appraisals[requestId][i].value);
            }
            // would need division for average
            finalValues[request.propertyId] = sum;
        }
        
        request.completed = true;
        emit AppraisalFinalized(request.propertyId);
    }
}

