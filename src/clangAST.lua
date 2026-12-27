skt = require("socket")
yy = require("yyjson-nd")

canProvide = {"__send2Castle"}

function tern(b,y,n)
	if b then return y end
	return n
end

function aInB(A,b)
	local mt = getmetatable(b).name
	local pairer = tern((mt=="yyjson_mut_mt") or (mt=="yyjson_mt"), yyIPairs, ipairs)
	for _,a in pairer(b) do if a == A then return true end end
	return false
end

function split(s,D) -- split string by delimeter
	local o = {}
	local d = D:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%1")
	d = string.format("([^%s]*)%s?",d,d)
	if D == "" then d = "(.)" end
	for a in s:gmatch(d) do table.insert(o,a) end
	return o
end

function printf(a,...)
	local raw = skt.gettime()
	local pref = string.format("[clangAST.lua] %s.%03d",os.date("%Y/%m/%d %X",math.floor(raw)),math.floor((raw*1000))%1000)
	local function internal(s)
		print(pref,"--",s)
	end
	local o = string.format(tostring(a),...)
	local oLn = split(o,"\n")
	for _,l in ipairs(oLn) do internal(l) end
end

function printfWrap(a,...)
	local o = string.format(tostring(a),...)
	local s = {}
	local d = ""
	for _,c in ipairs(split(o,d)) do
		(function()
			local more = (#c)+(#d)
			if #s == 0 or ((#(s[#s]))+more) > 76 then
				table.insert(s,c)
				return
			end
			s[#s] = s[#s]..d..c
		end)()
	end
	printf("%s",table.concat(s,"\n"))
end

--[[function keyinator(T)
	function internal(t,d)
		local branches = {m="|-- ",l="`-- ",afterM="|   ",afterL="    "}
		local function report(K,k)
			local fn = ({string = function(v)return dkjson.encode(v)end, number = tostring, boolean = tostring})[type(t[K])]
			printf("%s",table.concat({d,branches[k],K,string.format(" (%s)",tern(type(fn)=="function",fn,type)(t[K]).."")},""))
		end
		if type(t) ~= "table" then return end
		local nonTbls = {}
		local tbls = {}
		for k, v in ipairs({"FPEvalMethod","access","anyInit","argType","array_filler","baseInit","bases","begin","boundToLValueRef","canConstDefaultInit","canOverflow","canPassInRegisters","castKind","cc","cleanupsHaveSideEffects","col","completeDefinition","computeLHSType","computeResultType","const","constexpr","constructionKind","containsUnexpandedPack","conversionFunc","copyAssign","copyCtor","ctorType","decl","defaultArg","defaultCtor","defaultedIsConstexpr","definitionData","depth","desugaredQualType","dtor","end","exceptionSpec","exists","expansionLoc","explicitlyDefaulted","explicitlyDeleted","field","file","fixedUnderlyingType","foundReferencedDecl","fpoptions","hadMultipleCandidates","hasBraces","hasConstParam","hasConstexprNonCopyMoveConstructor","hasElse","hasUserDeclaredConstructor","hasVar","hasVariantMembers","id","implicit","implicitHasConstParam","includedFrom","index","inherited","inherited from","init","initStyle","inline","inner","irrelevant","isAbstract","isAggregate","isAlias","isArray","isArrow","isBitfield","isConstexpr","isData","isDependent","isEmpty","isExpr","isFunction","isGlobal","isImplicit","isInline","isInstantiationDependent","isLiteral","isMacroArgExpansion","isNested","isPOD","isPack","isParameterPack","isPartOfExplicitCast","isPlacement","isPolymorphic","isPostfix","isReferenced","isStandardLayout","isTrivial","isTriviallyCopyable","isUsed","kind","language","line","list","loc","lookups","mangledName","member","message","moveAssign","moveCtor","name","needsImplicit","needsOverloadResolution","nominatedNamespace","nonOdrUseReason","nonTrivial","nrvo","offset","opcode","operatorDeleteDecl","operatorNewDecl","originalNamespace","ownedTagDecl","pack_index","parentDeclContextId","path","presumedLine","previousDecl","pure","qualType","qualifier","qualifiers","range","refQualifier","referencedDecl","referencedMemberDecl","scopedEnumTag","simple","size","spellingLoc","storageClass","storageDuration","tagUsed","target","temp","templateName","tokLen","transformKind","trivial","type","typeAliasDeclId","userDeclared","userProvided","usesADL","value","valueCategory","variadic","virtual","visibility","volatile","writtenAccess","zeroing"}) do
			(function()
				if type(v)=="table" then return table.insert(tbls,k) end
				table.insert(nonTbls,k)
			end)()
		end
		local all = nonTbls
		for _,k in ipairs(tbls) do table.insert(all,k) end
		for idx,K in ipairs(all) do
			local k = tern(idx==#all,"l","m")
			report(K,k)
			if type(t[K])=="table" then internal(t[K],d..branches["after"..k:upper()]) end
		end
	end
	printf("<keyinator input>")
	internal(T,"")
end]]

function bench(fn,...)
	local str = ...
	if str == nil then str = "finished" end
	local a = skt.gettime()
	local res = {fn(table.unpack({...},2))}
	printf("%s in %.02fs",str,skt.gettime()-a)
	return table.unpack(res)
end

function yyIPairs(yyArr)
	local idx = 0
	return function()
		local ret = {idx,yyArr[idx]}
		idx = idx + 1
		if ret[2]~=nil then return table.unpack(ret) end
	end
end

function yyLen(yyArr)
	local o = 0
	for O in yyIPairs(yyArr) do o = O+1 end
	return o
end

function findInAst(kind,F,...)
	local xtra = {}
	local function separateK(k)
		local O = split(k,".")
		local o = {}
		local idx = 1
		while idx <= #O do
			local s = O[idx]
			while s[#s] == "\\" do
				if O[idx+1]==nil then break end
				idx = idx + 1
				s = s..O[idx]
			end
			table.insert(o,s)
			idx = idx + 1
		end
		return o
	end
	local function add2xtra(K,V)
		local function escK(...)
			local esc = {}
			for _,k in ipairs({...}) do table.insert(esc,({k:gsub("\\.","\\.")})[1]) end
			return table.concat(esc,".")
		end
		local function internal(K,V,first)
			if first then K = escK(K) end
			if type(V) == "table" then
				for k, v in pairs(V) do internal(K.."."..esc(k),v,false) end
				return
			end
			if type(xtra[K]) ~= "table" then xtra[K] = {} end
			table.insert(xtra[K],V)
		end
		internal(K,V,true)
	end
	local args = {...}
	if type(F) == "table" then table.insert(args,1,F) end
	for _,a in ipairs(args) do for k, v in pairs(a) do add2xtra(k,v) end end
	local fn = (function(realFn)
		return function(inn)
			for K, values in pairs(xtra) do
				local base = inn
				for _,k in ipairs(separateK(K)) do base = base[k] end
				for _,v in ipairs(values) do
					if base==v then return realFn(inn) end
				end
			end
			return false
		end
	end)(tern(type(F)=="function",F,function()return(true)end))
	for aIdx,a in ipairs(ast) do
		for _,inn in yyIPairs(a.inner) do
			if (inn.kind == kind) and fn(inn) then return inn end
		end
	end
	return nil
end

function parseFn(fn)
	local function doFn(fn)
		o[fn.name] = (function()
			local name = fn.name
			local inner = fn.inner
			local args = yyLen(inner)-1
			local last = inner[args]
			if last==nil or (last.kind~="CompoundStmt" and (not (aInB(name,canProvide)))) then error(string.format("cant provide func \"%s\"",name)) end
			printf("%d args, %d statements in body (%s)", args, yyLen(last.inner), name)
			for idx, s in yyIPairs(last.inner) do
				printf("statement #%d: %s", idx+1, s.kind)
				if s.kind == "CallExpr" then
					printfWrap(s)
				end
			end
		end)()
	end
	local o = {}
	doFn(fn)
	return o
end

printf("parsing asts…")
ast = bench(function()
	local res = {}
	for idx,f in ipairs({table.unpack(arg)}) do
		local fIO = io.open(f,"rb")
		table.insert(res,yy.load_mut(fIO:read("*a")))
		fIO:close()
	end
	return res
end,"yyjson-nd parsed jsons")
bench(function()
	parseFn(findInAst("FunctionDecl", {name = "main"}))
end,"functions got parsed")
