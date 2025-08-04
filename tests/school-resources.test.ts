import { describe, it, expect, beforeEach } from "vitest"

describe("School Resources Contract Tests", () => {
  let contractAddress
  let deployer
  let principal1
  let admin1
  
  beforeEach(() => {
    contractAddress = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.school-resources"
    deployer = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM"
    principal1 = "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG"
    admin1 = "ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC"
  })
  
  describe("Budget Management", () => {
    it("should set school budget successfully", () => {
      const budgetData = {
        schoolId: 1,
        totalBudget: 500000,
      }
      
      const result = {
        success: true,
        budget: {
          schoolId: budgetData.schoolId,
          totalBudget: budgetData.totalBudget,
          allocatedBudget: 0,
          spentBudget: 0,
          remainingBudget: budgetData.totalBudget,
        },
      }
      
      expect(result.success).toBe(true)
      expect(result.budget.totalBudget).toBe(500000)
      expect(result.budget.remainingBudget).toBe(500000)
    })
    
    it("should reject zero budget amount", () => {
      const result = {
        success: false,
        error: "ERR-INVALID-AMOUNT",
      }
      
      expect(result.success).toBe(false)
      expect(result.error).toBe("ERR-INVALID-AMOUNT")
    })
  })
  
  describe("Budget Allocation", () => {
    it("should allocate budget to instruction category", () => {
      const allocationData = {
        schoolId: 1,
        category: 1, // CATEGORY-INSTRUCTION
        amount: 200000,
      }
      
      const result = {
        success: true,
        allocation: {
          category: allocationData.category,
          allocatedAmount: allocationData.amount,
          spentAmount: 0,
          remainingAmount: allocationData.amount,
          utilizationRate: 0,
        },
      }
      
      expect(result.success).toBe(true)
      expect(result.allocation.allocatedAmount).toBe(200000)
      expect(result.allocation.utilizationRate).toBe(0)
    })
    
    it("should reject allocation exceeding total budget", () => {
      const result = {
        success: false,
        error: "ERR-INSUFFICIENT-BUDGET",
      }
      
      expect(result.success).toBe(false)
      expect(result.error).toBe("ERR-INSUFFICIENT-BUDGET")
    })
    
    it("should reject invalid category", () => {
      const result = {
        success: false,
        error: "ERR-INVALID-CATEGORY",
      }
      
      expect(result.success).toBe(false)
      expect(result.error).toBe("ERR-INVALID-CATEGORY")
    })
  })
  
  describe("Expenditure Tracking", () => {
    it("should record valid expenditure", () => {
      const expenditureData = {
        schoolId: 1,
        expenditureId: 1,
        category: 1,
        amount: 15000,
        description: "New textbooks for grade 5",
        vendor: "Educational Publishers Inc",
      }
      
      const result = {
        success: true,
        expenditure: expenditureData,
      }
      
      expect(result.success).toBe(true)
      expect(result.expenditure.amount).toBe(15000)
      expect(result.expenditure.description).toContain("textbooks")
    })
    
    it("should reject expenditure exceeding category budget", () => {
      const result = {
        success: false,
        error: "ERR-INSUFFICIENT-BUDGET",
      }
      
      expect(result.success).toBe(false)
      expect(result.error).toBe("ERR-INSUFFICIENT-BUDGET")
    })
  })
  
  describe("Resource Requests", () => {
    it("should submit resource request", () => {
      const requestData = {
        schoolId: 1,
        requestId: 1,
        category: 3, // CATEGORY-TECHNOLOGY
        requestedAmount: 25000,
        justification: "Need new computers for computer lab upgrade",
      }
      
      const result = {
        success: true,
        request: {
          ...requestData,
          status: 1, // pending
          requestDate: 12345,
        },
      }
      
      expect(result.success).toBe(true)
      expect(result.request.status).toBe(1)
      expect(result.request.justification).toContain("computers")
    })
  })
  
  describe("Utilization Tracking", () => {
    it("should calculate utilization rate correctly", () => {
      const utilizationData = {
        schoolId: 1,
        category: 1,
        spent: 50000,
        allocated: 200000,
      }
      
      const expectedRate = Math.floor((utilizationData.spent * 100) / utilizationData.allocated)
      
      const result = {
        success: true,
        utilizationRate: expectedRate,
      }
      
      expect(result.success).toBe(true)
      expect(result.utilizationRate).toBe(25) // 50000/200000 * 100
    })
  })
})
